# Weather Shocks and Online Demand – Does heavy rain reduce orders?

> [!IMPORTANT]
> **Heavy-rain days have about 8% fewer online orders, but I cannot say that rain is the cause.**
> - **Size:** −8% on days with 20 mm of rain or more (95% range: −14% to −2%).
> - **Where:** only in the South and Southeast of Brazil. The other regions show no clear drop.
> - **Doubt:** orders were already unusual four and five days before the rain, and no loss is visible over the following week.
> - **Correction:** earlier versions of this page said 9%, "stable" and "causal". They went further than the thesis and the data.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/checks-dark.svg">
  <img alt="Change in orders on a heavy-rain day: main estimate −8%, 15 mm −4%, 25 mm −9%, 30 mm −7%, without Black Friday week −7%, without November −6%, without São Paulo and Rio −7%. Four of the seven ranges include zero." src="assets/checks-light.svg">
</picture>

**[Check script](check_thesis.R)** · [Results](output) · [Thesis notebook](notebook/cipe-thesis.Rmd) · [Data sources](data/README.md)

## Goal

An online store sees fewer orders on some rainy days. **Does heavy rain reduce online demand, and should a business plan for it?**

## Context

- **Project:** my master's thesis in Data Science for Economics, University of Milan (2026).
- **Orders:** 26,803 orders from the Brazilian marketplace Olist in 2017.
- **Places:** 121 cities with orders in every month of the year. They hold 61% of all orders placed in 2017.
- **Panel:** one row per city and day (44,165 rows). 73% of them have no order.
- **Weather:** daily rain and temperature from Open-Meteo.

| Term | What it means here |
|---|---|
| **Heavy-rain day** | A day with 20 mm of rain or more in that city |
| **City and date comparison** | Each city is compared with itself on other days, and with other cities on the same day |
| **95% range** | The values of the effect that fit the data well |
| **Pre-trend** | A change that starts before the event and casts doubt on the event as its cause |
| **Wet spell** | Several heavy-rain days close together |

## Skills

- **Data engineering:** joining orders, weather and population into one panel
- **Econometrics:** count models with city and date effects, event study
- **Causal thinking:** testing whether the assumptions hold
- **Critical review:** finding data errors in my own thesis

## Tech Stack

![R](https://img.shields.io/badge/R-276DC3?logo=r&logoColor=white)
![fixest](https://img.shields.io/badge/fixest-276DC3)
![lme4](https://img.shields.io/badge/lme4-276DC3)
![tidyverse](https://img.shields.io/badge/tidyverse-1A162D?logo=tidyverse&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?logo=python&logoColor=white)

## Results

### Where the drop appears

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/regions-dark.svg">
  <img alt="Change in orders on a heavy-rain day by region: South −23%, Southeast −10%, North −5%, Center-West +31%, Northeast +33%. Only the ranges of South and Southeast exclude zero." src="assets/regions-light.svg">
</picture>

- **The evidence is small.** Heavy-rain days have 784 orders in the whole year. If rain is the cause, about 70 orders were lost.
- **Two cities weigh a lot.** São Paulo and Rio de Janeiro hold 35% of orders. Without them, the drop is −7% and its range includes zero.

### What happens before and after

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/event-days-dark.svg">
  <img alt="Change in orders around the first heavy-rain day. Five days before +9%, four days before +14%, rain day −9%. The days after are close to zero." src="assets/event-days-light.svg">
</picture>

- **Before:** orders are 9% and 14% higher five and four days before the rain. The seven days before are not all zero (p = 0.0009).
- **After:** the rain day and the seven days after add up to no clear change (range: −22% to +19%).

### The four questions of the thesis

| Question | Answer |
|---|---|
| **Do heavy-rain days have fewer orders?** | Yes, about 8%, with doubts about timing |
| **Does weather explain delivery delays?** | Little. Routes, shipment and calendar explain 20% of the differences in delivery time, weather and calendar 2% |
| **Do fun products react more than useful ones?** | Not shown. The difference is too uncertain |
| **Do rainy cities react less, because they are used to rain?** | Cannot say. 16 cities had faulty rain history |

## Recommendation

| Area | Recommended action | Business reason |
|---|---|---|
| **Daily planning** | Expect slightly fewer orders on heavy-rain days in the South and Southeast | −10% to −23% there, on the rain day only |
| **Revenue forecast** | Do not cut the weekly forecast for rain | No loss is visible over the week, although the estimate is imprecise |
| **Delivery promises** | Base them on route and distance before weather | Routes explain far more of delivery time ([delivery project](https://github.com/alyssahoang/olist-delivery-lead-time-multilevel)) |
| **Next test** | Repeat with more years and larger order numbers | 784 orders on heavy-rain days are too few |

---

## Approach

```mermaid
flowchart LR
    A["Orders<br/>Olist"] --> D["<b>121</b> cities ×<br/><b>365</b> days"]
    B["Daily rain<br/>Open-Meteo"] --> D
    C["Population<br/>IBGE"] --> D
    D --> E["Compare rainy and<br/>dry days: <b>−8%</b>"]
    E --> F["Days before<br/>and after"]
    E --> G["Other limits,<br/>months, regions"]
    F --> H["Association,<br/>not proven cause"]
    G --> H
```

### 1. Business understanding

**Goal:** find out whether heavy rain changes online demand enough to plan for it.

- Rain could reduce orders (people are busy or worried about delivery) or raise them (people avoid shops).
- A lost order and a delayed order look the same on the rain day, so the following days matter.

### 2. Data understanding

- Found that 73% of city-days have no order, so a model for counts is needed.
- Found that the 121 cities were chosen because they had orders every month. Smaller cities are not represented.
- Found, after the thesis, that 16 cities have zero rain in every past year. That is impossible, so the download most likely failed.

### 3. Data preparation

- Built one row per city and day, including days without orders.
- Marked heavy-rain days (20 mm or more) and wet spells.
- Kept 43,681 rows in the model, because no city had an order from 1 to 4 January.

### 4. Modelling

- Used a Poisson model with city and date effects, and temperature as a control.
- Followed orders from seven days before to seven days after the first heavy-rain day.
- Repeated the model with other rain limits, months, cities, regions and ways to measure uncertainty.

### 5. Evaluation

- **Does the main estimate repeat? Yes.** The check script gives the same −8.1% as the thesis.
- **Is it stable across rain limits? Partly.** It is −4% at 15 mm, −9% at 25 mm and −7% at 30 mm. More rain does not mean a larger drop.
- **Does it survive without November? Not clearly.** It becomes −6%, and the range includes zero.
- **Is the period before the rain calm? No.** Orders are higher four and five days before.
- **How large a disturbance would remove the result? A small one.** The limit is 0.13 in the thesis (HonestDiD test), on a scale where 1 is as large as the changes seen before the rain.
- **Do wet spells reduce orders? Not shown.** The estimate for the longest spells is −15%, from 91 orders, and its range includes zero.

### 6. Key decisions and trade-offs

| Stage | Decision | Why | Trade-off |
|---|---|---|---|
| Data preparation | **Keep days without orders** | Leaving them out would hide the days when demand is zero | Most rows are zero |
| Data preparation | **Keep cities with orders every month** | City effects need regular data | Small cities are left out |
| Modelling | **Compare within city and within date** | It removes city size, seasons and national events | Local events that coincide with rain remain |
| Modelling | **Set heavy rain at 20 mm** | It marks days that disturb daily life | Other limits give other sizes |
| Evaluation | **Report the failed timing test** | A reader should know how strong the claim is | A weaker headline |

### 7. What changed my mind

- **This page said more than my thesis.** The thesis reports 8%, mixed timing tests and a limit of 0.13. The page said 9%, "stable" and 0.4 to 0.5.
- **I quoted an effect for wet spells (−11% to −13%).** The result tables do not support it.
- **I wrote that major storms cut demand by 7–15%.** The estimates do not support that range.
- **I checked the rain history only after submitting.** Without the 16 faulty cities, the adaptation estimate falls from +0.034 to +0.007, with p = 0.88. The main −8% does not depend on the faulty history.
- **Part of the delivery analysis is weaker than it looks.** 34% of orders had no matching weather and were counted as dry days with average temperature. The thesis estimate for delivery in extreme rain uses two almost identical rain variables together and is not reliable.

### 8. Limitations

> [!WARNING]
> **The result is an association.** Orders moved before the rain, and 784 orders from one year cannot settle the cause.

- **One year and one marketplace.** November, with Black Friday, carries part of the result.
- **Weather is measured per city,** and large cities have dry and wet districts on the same day.
- **Nearby cities share the same rain,** so they are not fully independent.
- **The thesis itself is not published here.** The notebook contains its analysis, including the statements corrected above.
- **The weather download script** needs a helper file that is not in this repo.

## Run it

<details>
<summary>Show the commands</summary>

```bash
Rscript check_thesis.R    # figures used in this README, needs data.table and fixest
python make_charts.py     # needs pandas
```

The thesis notebook needs the raw data described in `data/README.md`:

```r
rmarkdown::render("notebook/cipe-thesis.Rmd")
```

</details>

## Structure

<details>
<summary>Show the folders</summary>

```text
weather-shocks-ecommerce-thesis/
├── check_thesis.R    # repeats the main result and its checks
├── make_charts.py
├── output/           # readme_*.csv hold the figures used here, the rest comes from the thesis
├── assets/           # charts
├── data/             # weather, product groups and sources
├── scripts/          # weather download
└── notebook/         # thesis analysis
```

</details>
