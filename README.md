# Retail Sales Analysis and Power BI Dashboard

**How healthy is a Cambodian minimart chain's growth, and why did one region suddenly lose sales?**

| | |
|---|---|
| **Domain** | Retail, sales performance |
| **Data** | 190,000 sales lines (a sample of receipts) from 20 stores, 109 products and 5,200 loyalty members, 2023 to 2025 |
| **Tools** | Power BI data model and DAX, SQL (SQLite, PostgreSQL), Python (pandas, matplotlib) |
| **Deliverables** | Star schema, DAX measures, three-page dashboard specification, SQL analysis, analysis notebook |
| **Relevant roles** | Data Analyst, BI Analyst, MIS Reporting Analyst |

## Summary

Headline sales growth of about **15% a year** looks strong, but only **7 to 8% is like-for-like**: about half comes from opening new stores. Behind the averages are a three-month collapse in one region, a store that buys its sales with discounts, a new store that never took off, and a clear shift in what customers buy.

## Key findings

1. **Siem Reap lost about 40% of its sales in mid-2025.** From 12 May to 31 August, sales were 32 to 44% below the year before. Beverages, dairy and ready-to-eat fell by about 90% while other categories moved much less. Only refrigerated goods disappeared, suddenly, and they came back just as suddenly: almost certainly a cold-chain or supply failure, not a fall in demand.
2. **Growth is half new stores.** Total growth was 15.6% in 2024 and 14.7% in 2025, but 7.0% and 8.0% like-for-like.
3. **One store buys its sales with discounts.** Battambang Market ranks 5th in sales but gives a 9.4% discount against about 1.2% elsewhere, and earns the lowest gross margin: 18.3% against about 25%.
4. **One new store never ramped up.** Kampot Riverside has stayed at 43 to 50% of a mature store's sales for 18 months, while the other new stores reached 80 to 110% within a year.
5. **The product mix is shifting.** Ready-to-eat food grew 140% in two years and has the best margin (37%). Phone cards fell 59% and earn under 6%.
6. **Loyalty members and digital payments are growing.** Members spend about 36% more per receipt, and their share of sales rose from 32% to 48%. KHQR payments rose from about a quarter of sales to more than half.
7. **Holidays move sales out of the capital.** On Khmer New Year, Pchum Ben and the Water Festival, Phnom Penh stores fall about 40% while provincial stores rise about 50%.

## Recommendations

1. **Set a stock-out alert:** a category with almost no sales in a store for 3 days triggers a call. This would have caught the Siem Reap problem in its first week.
2. **Report like-for-like growth next to total growth,** so new stores cannot hide weak existing ones.
3. **Require approval for discounts above a set limit,** starting with Battambang Market.
4. **Review Kampot Riverside's location and format** before investing further.
5. **Give phone card shelf space to ready-to-eat food,** starting with a test in a few stores.
6. **Shift holiday stock from Phnom Penh to the provinces.**

## Charts

![Siem Reap sales compared with last year](docs/images/siem_reap_sales_drop.png)

![Refrigerated items in Siem Reap, week by week](docs/images/refrigerated_weekly.png)

![Store sales and gross margin](docs/images/store_margin.png)

![New store ramp-up](docs/images/new_store_ramp_up.png)

## Power BI dashboard design

The reporting layer is designed for Power BI:

- **[Star schema](docs/star_schema.md):** one sales fact table with date, store, product and customer dimensions.
- **[DAX measures](docs/DAX_MEASURES.md):** every measure with its formula and an explanation, including year-on-year growth, like-for-like growth for stores open in both periods, gross margin, discount rate, items per receipt and average receipt value.
- **[Dashboard specification](docs/DASHBOARD_SPEC.md):** three pages (executive overview, stores, products and customers) with every visual, filter and the story each page tells.
- The tables in `data/raw/` are already in star-schema form, ready to import.

## Approach

1. **Modelled the data as a star schema,** so every chart and measure uses the same definitions.
2. **Separated real growth from new stores** with a like-for-like measure.
3. **Compared stores on margin and discount,** not only on sales.
4. **Broke the regional drop into its parts:** number of receipts, items per receipt and price, then category and week, until only one explanation fitted.
5. **Checked holiday effects day by day,** because Khmer holidays move between months from year to year.

## Repository structure

```
retail-sales-powerbi-dashboard/
├── data/raw/                  # fact_sales, dim_date, dim_store, dim_product, dim_customer
├── docs/
│   ├── star_schema.md         # data model (Mermaid diagram)
│   ├── DAX_MEASURES.md        # DAX measures, written and explained
│   ├── DASHBOARD_SPEC.md      # Power BI pages, visuals, filters and story
│   ├── data_dictionary.md
│   └── images/
├── notebooks/analysis.ipynb   # full analysis with charts and commentary
├── sql/
│   ├── schema.sql, postgres_schema.sql
│   └── analysis.sql           # business questions, each answered and explained
├── src/
│   ├── sql_runner.py          # runs analysis.sql block by block
│   ├── run_checks.py          # 14 automated checks
│   └── scenario.py            # settings for the simulated data
└── generate_data.py
```

## Skills demonstrated

- **Dimensional modelling** and a PostgreSQL schema with keys and constraints
- **DAX:** time intelligence, like-for-like comparison, ratio measures
- **SQL:** window functions, year-on-year comparison, breaking a sales change into its drivers
- **Root-cause analysis:** ruling out explanations until one remains
- **Dashboard design:** a page-by-page specification with a clear story

## How to run

Requires Python 3.11 or newer.

```bash
python -m venv .venv
.venv\Scripts\activate          # Windows. On macOS or Linux: source .venv/bin/activate
pip install -r requirements.txt

python generate_data.py          # rebuilds the data and the SQLite database (fixed seed: same result every time)
jupyter lab notebooks/analysis.ipynb
python src/run_checks.py         # automated checks of the results
```

## About the data

All data is synthetic, generated by `generate_data.py` with a fixed seed. It is designed to be realistic for Cambodia: romanized Khmer names, real provinces, riel and US dollars, +855 phone numbers. The business scenario behind it (trends, events and data problems) is set in `src/scenario.py`. No real people or organisations are included. Sales are a sample of receipts, so totals support comparisons, not the size of the chain.

## Limitations

- The data is a synthetic sample of receipts, so small groups are noisy.
- There is no stock data, so the cause in Siem Reap is inferred from the sales pattern, not confirmed.
- Loyalty results show a relationship, not proof that the card causes higher spending.
