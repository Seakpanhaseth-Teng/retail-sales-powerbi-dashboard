# Star schema

```mermaid
erDiagram
    dim_date     ||--o{ fact_sales : date
    dim_product  ||--o{ fact_sales : product_id
    dim_store    ||--o{ fact_sales : store_id
    dim_customer ||--o{ fact_sales : customer_id

    fact_sales {
        int sale_line_id PK
        int transaction_id
        date date FK
        int store_id FK
        int product_id FK
        int customer_id FK
        int quantity
        decimal net_sales_usd
        decimal cost_usd
    }
    dim_date {
        date date PK
        int year
        string year_month
        string holiday_season
    }
    dim_product {
        int product_id PK
        string category
        string brand
    }
    dim_store {
        int store_id PK
        string region
        string store_type
        date open_date
    }
    dim_customer {
        int customer_id PK
        string member_type
    }
```

## Setup in Power BI Desktop
1. **Get data > Text/CSV** and load the 5 files in `data/raw/`.
2. Set `date`, `open_date` and `join_date` to type *Date*, and all IDs to *Whole number*.
3. Create the 4 relationships above: one-to-many, single direction, from dimension to fact.
4. Delete the relationship Power BI may create between `dim_customer[home_store_id]` and `dim_store[store_id]`. It would add a second path to the fact table.
5. Right-click `dim_date` > **Mark as date table** and choose `date`.
6. Sort `month_name` by `month_no`.

## Why a star schema?
- Each business question becomes "a number from the fact table, split by a dimension".
- Filters move in one direction, so results are predictable.
- Product or store details are stored once, not on 190,000 rows.
