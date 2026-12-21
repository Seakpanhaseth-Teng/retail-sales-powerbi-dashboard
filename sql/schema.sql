-- SQLite star schema for the retail sales project. Dates are ISO text (YYYY-MM-DD).
PRAGMA foreign_keys = ON;

CREATE TABLE dim_date (
    date           TEXT PRIMARY KEY,
    year           INTEGER NOT NULL,
    quarter        TEXT NOT NULL,
    month_no       INTEGER NOT NULL,
    month_name     TEXT NOT NULL,
    year_month     TEXT NOT NULL,
    day_of_week    TEXT NOT NULL,
    is_weekend     INTEGER NOT NULL,
    holiday_name   TEXT,              -- the public holiday itself
    holiday_season TEXT               -- the holiday plus the 7 days before it
);

CREATE TABLE dim_product (
    product_id   INTEGER PRIMARY KEY,
    product_name TEXT NOT NULL,
    category     TEXT NOT NULL,
    brand        TEXT NOT NULL,
    list_price   REAL NOT NULL,       -- 2023 price in USD
    unit_cost    REAL NOT NULL        -- 2023 cost in USD
);

CREATE TABLE dim_store (
    store_id   INTEGER PRIMARY KEY,
    store_name TEXT NOT NULL UNIQUE,
    province   TEXT NOT NULL,
    region     TEXT NOT NULL,
    store_type TEXT NOT NULL,
    open_date  TEXT NOT NULL,
    size_sqm   INTEGER NOT NULL
);

CREATE TABLE dim_customer (
    customer_id   INTEGER PRIMARY KEY, -- 0 = shopper without a loyalty card
    member_type   TEXT NOT NULL,       -- Loyalty or Non-member
    gender        TEXT,
    age_band      TEXT,
    join_date     TEXT,
    home_store_id INTEGER REFERENCES dim_store(store_id)
);

CREATE TABLE fact_sales (
    sale_line_id   INTEGER PRIMARY KEY,
    transaction_id INTEGER NOT NULL,
    date           TEXT NOT NULL REFERENCES dim_date(date),
    hour           INTEGER NOT NULL,
    store_id       INTEGER NOT NULL REFERENCES dim_store(store_id),
    product_id     INTEGER NOT NULL REFERENCES dim_product(product_id),
    customer_id    INTEGER NOT NULL REFERENCES dim_customer(customer_id),
    payment_method TEXT NOT NULL,
    quantity       INTEGER NOT NULL,   -- negative = return
    unit_price     REAL NOT NULL,
    discount_usd   REAL NOT NULL,
    net_sales_usd  REAL NOT NULL,      -- quantity * unit_price - discount
    cost_usd       REAL NOT NULL
);

CREATE INDEX ix_sales_date    ON fact_sales(date);
CREATE INDEX ix_sales_store   ON fact_sales(store_id);
CREATE INDEX ix_sales_product ON fact_sales(product_id);
