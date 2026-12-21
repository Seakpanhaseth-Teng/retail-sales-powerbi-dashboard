-- PostgreSQL version. Load the CSVs with the \copy lines at the bottom.

CREATE TABLE dim_date (
    date           DATE PRIMARY KEY,
    year           INTEGER NOT NULL,
    quarter        VARCHAR(80) NOT NULL,
    month_no       INTEGER NOT NULL,
    month_name     VARCHAR(80) NOT NULL,
    year_month     VARCHAR(80) NOT NULL,
    day_of_week    VARCHAR(80) NOT NULL,
    is_weekend     INTEGER NOT NULL,
    holiday_name   VARCHAR(80),              -- the public holiday itself
    holiday_season VARCHAR(80)               -- the holiday plus the 7 days before it
);

CREATE TABLE dim_product (
    product_id   INTEGER PRIMARY KEY,
    product_name VARCHAR(80) NOT NULL,
    category     VARCHAR(80) NOT NULL,
    brand        VARCHAR(80) NOT NULL,
    list_price   NUMERIC(12,4) NOT NULL,       -- 2023 price in USD
    unit_cost    NUMERIC(12,4) NOT NULL        -- 2023 cost in USD
);

CREATE TABLE dim_store (
    store_id   INTEGER PRIMARY KEY,
    store_name VARCHAR(80) NOT NULL UNIQUE,
    province   VARCHAR(80) NOT NULL,
    region     VARCHAR(80) NOT NULL,
    store_type VARCHAR(80) NOT NULL,
    open_date  DATE NOT NULL,
    size_sqm   INTEGER NOT NULL
);

CREATE TABLE dim_customer (
    customer_id   INTEGER PRIMARY KEY, -- 0 = shopper without a loyalty card
    member_type   VARCHAR(80) NOT NULL,       -- Loyalty or Non-member
    gender        VARCHAR(80),
    age_band      VARCHAR(80),
    join_date     DATE,
    home_store_id INTEGER REFERENCES dim_store(store_id)
);

CREATE TABLE fact_sales (
    sale_line_id   INTEGER PRIMARY KEY,
    transaction_id INTEGER NOT NULL,
    date           DATE NOT NULL REFERENCES dim_date(date),
    hour           INTEGER NOT NULL,
    store_id       INTEGER NOT NULL REFERENCES dim_store(store_id),
    product_id     INTEGER NOT NULL REFERENCES dim_product(product_id),
    customer_id    INTEGER NOT NULL REFERENCES dim_customer(customer_id),
    payment_method VARCHAR(80) NOT NULL,
    quantity       INTEGER NOT NULL,   -- negative = return
    unit_price     NUMERIC(12,4) NOT NULL,
    discount_usd   NUMERIC(12,4) NOT NULL,
    net_sales_usd  NUMERIC(12,4) NOT NULL,      -- quantity * unit_price - discount
    cost_usd       NUMERIC(12,4) NOT NULL
);

CREATE INDEX ix_sales_date    ON fact_sales(date);
CREATE INDEX ix_sales_store   ON fact_sales(store_id);
CREATE INDEX ix_sales_product ON fact_sales(product_id);

-- Run inside psql from the project folder (remove the leading dashes).
-- \copy dim_date FROM 'data/raw/dim_date.csv' WITH (FORMAT csv, HEADER true)
-- \copy dim_product FROM 'data/raw/dim_product.csv' WITH (FORMAT csv, HEADER true)
-- \copy dim_store FROM 'data/raw/dim_store.csv' WITH (FORMAT csv, HEADER true)
-- \copy dim_customer FROM 'data/raw/dim_customer.csv' WITH (FORMAT csv, HEADER true)
-- \copy fact_sales FROM 'data/raw/fact_sales.csv' WITH (FORMAT csv, HEADER true)
