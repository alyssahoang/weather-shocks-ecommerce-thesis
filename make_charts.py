"""Draw the README charts (light and dark SVG) from output/readme_*.csv.

    python make_charts.py        (run check_thesis.R first)
"""
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parent
THEMES = {
    "light": dict(bg="#ffffff", ink="#191919", soft="#666666", a="#257de0", b="#f47230", mute="#b8bec6"),
    "dark": dict(bg="#0d1117", ink="#efefef", soft="#9c9c9c", a="#338ced", b="#e76624", mute="#565d66"),
}
FONT = "-apple-system, 'Segoe UI', Helvetica, Arial, sans-serif"
read = lambda n: pd.read_csv(ROOT / "output" / f"readme_{n}.csv")
pct = lambda v: f"{'+' if v >= 0.5 else '−' if v <= -0.5 else ''}{abs(v):.0f}%"


def txt(x, y, s, t, size=15, color="ink", anchor="start", weight=400):
    return f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}" text-anchor="{anchor}" font-weight="{weight}" stroke="{t["bg"]}" stroke-width="4" paint-order="stroke" fill="{t[color]}">{s}</text>'


def head(t, H, title, sub):
    return [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 960 {H}" width="960" height="{H}" font-family="{FONT}" role="img"><title>{title}</title>',
            f'<rect width="960" height="{H}" fill="{t["bg"]}"/>', txt(24, 38, title, t, 22, weight=600), txt(24, 62, sub, t, 15, "soft")]


def line(x1, y1, x2, y2, c, w=1, dash=False):
    return f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{c}" stroke-width="{w}" stroke-linecap="round"' + (' stroke-dasharray="4 4"/>' if dash else "/>")


def forest(t, d, title, sub, lo, hi, ticks, left=290):
    T, row, sc = 100, 42, lambda v: left + (v - lo) / (hi - lo) * (880 - left)
    o = head(t, T + row * len(d) + 40, title, sub)
    o.append(line(sc(0), T - 12, sc(0), T + row * len(d), t["mute"], 1, True))
    for i, r in enumerate(d.itertuples()):
        y, sure = T + i * row + 14, r.low > 0 or r.high < 0
        c = t["a"] if sure else t["mute"]
        o += [txt(left - 14, y + 5, r.label, t, 15, "ink", "end"), line(sc(max(r.low, lo)), y, sc(min(r.high, hi)), y, c, 3),
              f'<circle cx="{sc(r.pct):.1f}" cy="{y}" r="7" fill="{c}" stroke="{t["bg"]}" stroke-width="2"/>', txt(892, y + 5, pct(r.pct), t, 15, weight=600)]
    o += [txt(sc(v), T + row * len(d) + 24, "no change" if v == 0 else pct(v), t, 13, "soft", "middle") for v in ticks]
    o += [f'<circle cx="32" cy="{T + row * len(d) + 19}" r="6" fill="{t["a"]}"/>', txt(44, T + row * len(d) + 24, "range excludes zero", t, 13, "soft")]
    return "\n".join(o + ["</svg>"]) + "\n"


def checks(t):
    keep = {"Main estimate": "Main estimate (20 mm)", "Rain of 15 mm or more": "Rain of 15 mm or more", "Rain of 25 mm or more": "Rain of 25 mm or more", "Rain of 30 mm or more": "Rain of 30 mm or more",
            "Without Black Friday week": "Without Black Friday week", "Without November": "Without November", "Without the two largest cities": "Without São Paulo and Rio"}
    d = read("checks").set_index("check").loc[list(keep)].reset_index()
    d["label"] = d.check.map(keep)
    return forest(t, d, "Orders fall in all seven versions, but four ranges include zero", "Change in orders on a heavy-rain day. The line is the 95% range", -20, 5, (-20, -10, 0))


def regions(t):
    d = read("checks").set_index("check").loc[["South", "Southeast", "North", "Center-West", "Northeast"]].reset_index()
    d["label"] = d.check
    return forest(t, d, "A clear drop appears only in the South and Southeast", "Change in orders on a heavy-rain day, by region. Ranges beyond the axis are cut", -60, 110, (-50, 0, 50, 100), 190)


def event(t):
    d = read("event_days")
    X, Y = (lambda v: 80 + (v + 7) / 14 * 800), (lambda v: 250 - v / 25 * 140)
    o = head(t, 420, "Orders were already unusual four and five days before the rain", "Change in orders around the first day of heavy rain, compared with other days. The line is the 95% range")
    for v in (-20, -10, 0, 10, 20):
        o += [line(80, Y(v), 880, Y(v), t["mute"], 1 if v == 0 else 0.5), txt(68, Y(v) + 5, pct(v) if v else "0%", t, 13, "soft", "end")]
    for r in d.itertuples():
        c = t["b"] if r.day in (-5, -4) else t["a"] if r.day == 0 else t["mute"]
        o += [line(X(r.day), Y(r.low), X(r.day), Y(r.high), c, 3), f'<circle cx="{X(r.day):.1f}" cy="{Y(r.pct):.1f}" r="6" fill="{c}" stroke="{t["bg"]}" stroke-width="2"/>']
        if r.day in (-5, -4, 0):
            o.append(txt(X(r.day) + 12, Y(r.pct) + 5, pct(r.pct), t, 14, weight=600))
        o.append(txt(X(r.day), 392, "rain" if r.day == 0 else f"{r.day:+d}".replace("-", "−"), t, 13, "soft", "middle"))
    o.append(txt(480, 412, "Days before and after", t, 13, "soft", "middle"))
    return "\n".join(o + ["</svg>"]) + "\n"


for name, theme in THEMES.items():
    for k, f in (("checks", checks), ("regions", regions), ("event-days", event)):
        (ROOT / "assets" / f"{k}-{name}.svg").write_text(f(theme), encoding="utf8", newline="\n")
