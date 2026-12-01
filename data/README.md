# Data sources

Not committed (size / licence):

| Source | Where | Used for |
|---|---|---|
| Olist Brazilian E-Commerce | https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce | orders, items, sellers, customers, products, geolocation |
| IBGE population estimates 2017 (`POP2017_20220905.xls`) | https://www.ibge.gov.br | city population offset |
| Open-Meteo daily weather | https://open-meteo.com — rebuild with `scripts/fetch_weather_customer_topcities_full_year.py` | city-day precipitation and temperature |

Committed here:

- `active_cities_weather_2017_openmeteo.csv` — scraped 2017 weather for active customer cities.
- `olist_category_mapping_for_weod.csv` — product category → hedonic / utilitarian mapping.
