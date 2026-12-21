# Dashboard specification

| | |
|---|---|
| **Users** | Sales director (pages 1 and 2), store operations manager (page 3) |
| **Decisions** | Where to invest, which products get shelf space, which stores need help |
| **Refresh** | Monthly |
| **Measures** | [DAX_MEASURES.md](DAX_MEASURES.md) |

## Rules for every page
- One row of filters at the top: year, region, store type.
- One highlight colour, grey for comparison. Green and red only for good and bad, always with a sign or label.
- No pie charts, gauges or double axes.
- Show that the data is a sample in a small note at the bottom.

## Page 1: Executive overview
*Question: are we growing, and is the growth healthy?*

| Visual | Fields | Notes |
|---|---|---|
| 5 cards | Total Sales, Sales YoY %, LFL Growth %, Gross Margin %, Average Transaction Value | LFL next to YoY, so nobody reads one without the other |
| Column and line chart | Axis: `year_month`. Column: Total Sales. Line: Sales Rolling 3M Avg | Same axis and unit for both |
| Matrix | Rows: `region`. Columns: `month_name`. Value: Sales YoY % | Red-grey-blue shading centred on 0. Needs one year selected |
| Bar chart | `region` by Total Sales | Click to filter the page |

**Story:** total growth, then how much of it is real, then where something looks wrong.

## Page 2: Product performance
*Question: which products earn their shelf space?*

| Visual | Fields | Notes |
|---|---|---|
| Scatter chart | Details: `category`. X: Sales YoY %. Y: Gross Margin %. Size: Total Sales | Top right = invest. Bottom left = review |
| Bar chart | `product_name` by Total Sales, Top N = 10 | Add a switch between best and worst 10 |
| Line chart | Axis: `year_month`. Legend: `category`. Value: Sales Rolling 3M Avg | Show at most 4 categories at once |
| Table | Product, Product Rank, Total Sales, Sales YoY %, Gross Margin %, Discount % | Sorted by sales |

**Story:** growth and margin together, then the individual products behind them.

## Page 3: Store deep-dive
*Question: which stores need attention, and why?*

| Visual | Fields | Notes |
|---|---|---|
| Store selector | `store_name` | Drill-through target from pages 1 and 2 |
| 4 cards | Receipts, Items per Receipt, Average Transaction Value, Discount % | These are the parts of sales, so a drop can be explained |
| Table | Store, Store Rank, Total Sales, Gross Margin %, Discount %, Sales per Sqm | Turn off interaction with the store selector |
| Matrix | Rows: `category`. Columns: `year_month`. Value: Total Sales | Shading by value. Empty cells are a warning sign |
| Bar chart | `holiday_season` by Holiday Uplift % | Helps plan stock and staff |

**Story:** pick a store, see which part of sales moved, then see which category moved.

## Before you call it finished
- [ ] Total Sales matches SQL Q01, and LFL Growth % matches Q07
- [ ] The region that dropped in 2025 is visible on page 1 within 10 seconds
- [ ] Chart titles state findings
- [ ] Screenshots of the 3 pages are in `docs/images/` and shown in the README
