# Data dictionary

Period: **1 January 2023 to 31 December 2025**. Currency: USD. All data, brands and shoppers are synthetic.

**The sales table is a sample.** It holds a small fixed share of receipts from each store, so the files stay laptop-sized. Use it for growth, shares and averages. Do not read the totals as the size of the chain.

Files are in `data/raw/`, and the same tables are in `data/retail.db`. They already form a star schema: see [star_schema.md](star_schema.md).

## fact_sales: one row per product on a receipt
| Column | Meaning |
|---|---|
| sale_line_id | Primary key |
| transaction_id | Receipt number. One receipt can have several rows |
| date, hour | When the sale happened. Stores open from 06:00 to 23:00 |
| store_id, product_id, customer_id | Links to the dimensions |
| payment_method | KHQR, Cash KHR or Cash USD. Amounts are stored in USD for all three |
| quantity | Items sold. **Negative means a return**, recorded on its own receipt |
| unit_price | Price per item on that date, before discount |
| discount_usd | Discount on the row |
| net_sales_usd | quantity x unit_price - discount_usd |
| cost_usd | Cost of the goods on the row |

## dim_date: one row per day
| Column | Meaning |
|---|---|
| date | Primary key |
| year, quarter, month_no, month_name, year_month, day_of_week, is_weekend | Calendar fields |
| holiday_name | Filled on the holiday itself: Khmer New Year, Pchum Ben or Water Festival |
| holiday_season | Filled on the holiday and the 7 days before it |

## dim_product: one row per product
| Column | Meaning |
|---|---|
| product_id, product_name, category, brand | Product details. Brand names are invented |
| list_price, unit_cost | 2023 values. Prices change later, so use `fact_sales` for sales and margin |

## dim_store: one row per store
| Column | Meaning |
|---|---|
| store_id, store_name, province, region | Store and location |
| store_type | Express, Standard or Flagship |
| open_date | Opening date. Some stores opened during the period |
| size_sqm | Floor area in square metres |

## dim_customer: one row per loyalty member
| Column | Meaning |
|---|---|
| customer_id | Primary key. **0 means a shopper without a loyalty card** |
| member_type | Loyalty or Non-member |
| gender, age_band, join_date, home_store_id | Empty for customer 0 |

## Simplifications
There is no stock, staff or promotion calendar, members only shop at their home store, and all prices rise once a year.
