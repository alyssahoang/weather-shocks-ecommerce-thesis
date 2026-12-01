#!/usr/bin/env python3
"""
Fetch full-year daily weather for customer cities using Open-Meteo Archive.

Selection:
  - Uses customer-side orders in the target year
  - Picks top N cities per macro-region (IBGE) by delivered order volume
  - City identity is disambiguated by state via city_key = normalized_city|STATE

Output:
  - output/customer_topcities_weather_{YEAR}_full_year_openmeteo.csv (default)
  - Includes: city_key, city, state, region, date, precip_mm, temp_c, lat, lon

Resume:
  - If output exists, script skips city_keys already present in the file.
"""

from __future__ import annotations

import argparse
import time
import unicodedata
from pathlib import Path

import pandas as pd
import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

import sys

PROJECT_ROOT = Path(__file__).resolve().parents[1]
if str(PROJECT_ROOT) not in sys.path:
    sys.path.insert(0, str(PROJECT_ROOT))

from scripts.brazil_regions import state_to_region  # noqa: E402

DATA_DIR = Path("data")
OUTPUT_DIR = Path("output")
DEFAULT_OUT_TEMPLATE = OUTPUT_DIR / "customer_topcities_weather_{year}_full_year_openmeteo.csv"

API_URL = "https://archive-api.open-meteo.com/v1/archive"
TZ = "America/Sao_Paulo"
THROTTLE_SEC = 0.25
MAX_RETRIES = 6
BACKOFF = 1.5


def normalize_city(text: str) -> str:
    if pd.isna(text):
        return ""
    text = str(text).strip().lower()
    text = unicodedata.normalize("NFKD", text)
    return "".join(ch for ch in text if not unicodedata.combining(ch))


def build_city_key(city: str, state: str) -> str:
    return f"{normalize_city(city)}|{str(state).strip().upper()}"


def build_session(use_env_proxy: bool = True) -> requests.Session:
    retry = Retry(
        total=MAX_RETRIES,
        backoff_factor=BACKOFF,
        status_forcelist=[429, 500, 502, 503, 504],
        allowed_methods=["GET"],
        raise_on_status=False,
    )
    adapter = HTTPAdapter(max_retries=retry)
    session = requests.Session()
    session.mount("https://", adapter)
    session.mount("http://", adapter)
    # Allow bypassing system proxy vars when API is blocked.
    session.trust_env = use_env_proxy
    return session


def fetch_weather(
    session: requests.Session, lat: float, lon: float, start_date: pd.Timestamp, end_date: pd.Timestamp
) -> pd.DataFrame:
    params = dict(
        latitude=float(lat),
        longitude=float(lon),
        start_date=start_date.date().isoformat(),
        end_date=end_date.date().isoformat(),
        daily="precipitation_sum,temperature_2m_mean",
        timezone=TZ,
    )
    resp = session.get(API_URL, params=params, timeout=90)
    resp.raise_for_status()
    daily = resp.json().get("daily", {})
    dates = pd.to_datetime(daily.get("time", []), errors="coerce")
    return pd.DataFrame(
        {
            "date": dates,
            "precip_mm": daily.get("precipitation_sum", []),
            "temp_c": daily.get("temperature_2m_mean", []),
        }
    ).dropna(subset=["date"])


def parse_args() -> argparse.Namespace:
    p = argparse.ArgumentParser()
    p.add_argument("--top-cities-per-region", type=int, default=50)
    p.add_argument(
        "--all-cities",
        action="store_true",
        help="Ignore --top-cities-per-region and fetch for all customer cities with delivered orders in the target year.",
    )
    p.add_argument(
        "--year",
        type=int,
        default=2018,
        help="Target calendar year for orders and weather window (default: 2018).",
    )
    p.add_argument(
        "--out",
        type=str,
        default=None,
        help="Output CSV path. Defaults to output/customer_topcities_weather_{year}_full_year_openmeteo.csv.",
    )
    p.add_argument("--throttle-sec", type=float, default=THROTTLE_SEC)
    p.add_argument(
        "--dry-run",
        action="store_true",
        help="Build the city list and exit without calling the weather API.",
    )
    p.add_argument(
        "--no-proxy",
        action="store_true",
        help="Ignore HTTP(S)_PROXY env vars (set session.trust_env = False) if a proxy blocks API calls.",
    )
    p.add_argument(
        "--city-list",
        type=str,
        help="CSV with preselected cities (columns: city_key, city, state, region). Skips top-cities-per-region logic.",
    )
    p.add_argument(
        "--offset",
        type=int,
        default=0,
        help="Skip this many target cities (after removing already-done) before scraping. Useful for batching.",
    )
    p.add_argument(
        "--max-cities",
        type=int,
        help="Maximum number of target cities to scrape in this run (after offset). Useful for batching.",
    )
    return p.parse_args()


def main() -> None:
    args = parse_args()
    year = int(args.year)
    start_date = pd.Timestamp(f"{year}-01-01")
    end_date = pd.Timestamp(f"{year}-12-31")

    out_path = Path(args.out) if args.out else DEFAULT_OUT_TEMPLATE.with_name(
        DEFAULT_OUT_TEMPLATE.name.format(year=year)
    )
    out_path.parent.mkdir(parents=True, exist_ok=True)

    geoloc = pd.read_csv(DATA_DIR / "olist_geolocation_dataset.csv")

    if args.city_list:
        city_list = pd.read_csv(args.city_list)
        required_cols = {"city_key", "city", "state", "region"}
        missing_cols = required_cols - set(city_list.columns)
        if missing_cols:
            raise ValueError(f"city_list missing columns: {missing_cols}")
        city_list["city_key"] = city_list["city_key"].astype(str).str.strip()
        city_list["city"] = city_list["city"].astype(str).str.strip()
        city_list["state"] = city_list["state"].astype(str).str.upper().str.strip()
        city_list["region"] = city_list["region"].astype(str).str.strip()
        selected = city_list
    else:
        orders = pd.read_csv(DATA_DIR / "olist_orders_dataset.csv")
        customers = pd.read_csv(DATA_DIR / "olist_customers_dataset.csv")

        orders["order_purchase_timestamp"] = pd.to_datetime(
            orders["order_purchase_timestamp"], errors="coerce"
        )
        orders = orders.dropna(subset=["order_purchase_timestamp"]).copy()
        orders["purchase_date"] = orders["order_purchase_timestamp"].dt.normalize()
        orders_2018 = orders[
            (orders["purchase_date"] >= start_date) & (orders["purchase_date"] <= end_date)
        ].copy()

        cust = customers.copy()
        cust["customer_state"] = cust["customer_state"].astype(str).str.upper().str.strip()
        cust["customer_city"] = cust["customer_city"].astype(str).str.strip()
        cust["region"] = cust["customer_state"].map(state_to_region)

        orders_2018 = orders_2018.merge(
            cust[["customer_id", "customer_city", "customer_state", "region"]],
            on="customer_id",
            how="left",
        )
        orders_2018 = orders_2018.dropna(subset=["customer_city", "customer_state"]).copy()
        orders_2018 = orders_2018[orders_2018["region"].astype(str).str.len() > 0].copy()
        orders_2018["city_key"] = [
            build_city_key(c, s)
            for c, s in zip(orders_2018["customer_city"], orders_2018["customer_state"])
        ]

        if "order_status" in orders_2018.columns:
            orders_2018 = orders_2018[orders_2018["order_status"] == "delivered"].copy()

        city_rank = (
            orders_2018.groupby(["region", "customer_state", "customer_city", "city_key"])["order_id"]
            .nunique()
            .rename("order_count")
            .reset_index()
            .sort_values(["region", "order_count"], ascending=[True, False])
        )
        if args.all_cities:
            selected = city_rank.copy()
        else:
            city_rank["rank_in_region"] = city_rank.groupby("region")["order_count"].rank(
                method="first", ascending=False
            )
            selected = city_rank[city_rank["rank_in_region"] <= args.top_cities_per_region].copy()

    # Normalize column names for downstream use
    if "customer_city" not in selected.columns and "city" in selected.columns:
        selected = selected.rename(columns={"city": "customer_city"})
    if "customer_state" not in selected.columns and "state" in selected.columns:
        selected = selected.rename(columns={"state": "customer_state"})

    # Attach coordinates (mean lat/lon per city_key from geolocation table)
    geo = geoloc.copy()
    geo["geolocation_state"] = geo["geolocation_state"].astype(str).str.upper().str.strip()
    geo["geolocation_city"] = geo["geolocation_city"].astype(str).str.strip()
    geo["city_key"] = [
        build_city_key(c, s)
        for c, s in zip(geo["geolocation_city"], geo["geolocation_state"])
    ]
    geo = geo.dropna(subset=["geolocation_lat", "geolocation_lng"])
    geo_coords = (
        geo.groupby("city_key", as_index=False)
        .agg(lat=("geolocation_lat", "mean"), lon=("geolocation_lng", "mean"))
        .dropna(subset=["lat", "lon"])
    )

    targets = selected.merge(geo_coords, on="city_key", how="left").dropna(
        subset=["lat", "lon"]
    )

    already_done: set[str] = set()
    if out_path.exists():
        try:
            existing = pd.read_csv(out_path, usecols=["city_key"])
            already_done = set(existing["city_key"].dropna().astype(str).unique().tolist())
        except Exception:
            already_done = set()

    targets_total = len(targets)
    targets = targets[~targets["city_key"].isin(already_done)].copy()

    # Apply batching (offset then head)
    if args.offset > 0:
        targets = targets.iloc[args.offset:]
    if args.max_cities:
        targets = targets.head(args.max_cities)

    if args.dry_run:
        print(f"Targets with coords (total): {targets_total}")
        print(f"Already done city_keys in output: {len(already_done)}")
        print(f"Remaining targets after resume: {len(targets)}")
        print(f"Year: {year}, window: {start_date.date()} to {end_date.date()}")
        print(f"Offset applied: {args.offset}, max_cities: {args.max_cities}")
        print(targets.head(20).to_string(index=False))
        return

    if len(targets) == 0:
        print(f"Nothing to do. All city_keys already present in {out_path}")
        return

    session = build_session(use_env_proxy=not args.no_proxy)
    total = len(targets)

    out_frames = []
    for idx, row in targets.reset_index(drop=True).iterrows():
        w = fetch_weather(session, row["lat"], row["lon"], start_date, end_date)
        w["city_key"] = row["city_key"]
        w["city"] = row["customer_city"]
        w["state"] = row["customer_state"]
        w["region"] = row["region"]
        w["lat"] = row["lat"]
        w["lon"] = row["lon"]
        out_frames.append(w)

        if (idx + 1) % 10 == 0 or (idx + 1) == total:
            chunk = pd.concat(out_frames, ignore_index=True)
            header = not out_path.exists()
            chunk.to_csv(out_path, mode="a", index=False, header=header)
            out_frames = []
            print(f"Progress: {idx+1}/{total} (appended)")

        time.sleep(float(args.throttle_sec))

    print(f"Done. Weather saved to {out_path}")


if __name__ == "__main__":
    main()
