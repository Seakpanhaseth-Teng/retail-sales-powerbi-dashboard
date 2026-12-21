-- =====================================================================
-- Analysis queries (SQLite). Each block answers one business question.
-- Run and check everything:  python src/run_checks.py --show
--
-- Definitions
--   Sales            net_sales_usd: after discounts, returns counted as negative
--   Receipts         distinct transaction_id with positive quantity (returns excluded)
--   ATV              average transaction value = sales on receipts / receipts
--   Gross margin %   (sales - cost) / sales
--   Like-for-like    only stores open for the whole of both periods compared
-- =====================================================================

-- @setup ---------------------------------------------------------------
-- One wide view saves repeating four joins in every question.
CREATE TEMP VIEW v AS
SELECT f.*, d.year, d.month_no, d.year_month, d.holiday_name, d.holiday_season,
       p.product_name, p.category, s.store_name, s.region, s.store_type, s.open_date, c.member_type
FROM fact_sales f
JOIN dim_date d     ON d.date = f.date
JOIN dim_product p  ON p.product_id = f.product_id
JOIN dim_store s    ON s.store_id = f.store_id
JOIN dim_customer c ON c.customer_id = f.customer_id;

-- @Q01 Headline numbers by year ------------------------------------------
-- Why: always start by sizing the data and checking the parts that can distort it.
-- Returns are small here, but counting them as receipts would overstate traffic.
SELECT year,
       COUNT(*)                                                        AS lines,
       COUNT(DISTINCT CASE WHEN quantity > 0 THEN transaction_id END)  AS receipts,
       SUM(quantity < 0)                                               AS return_lines,
       ROUND(SUM(net_sales_usd))                                       AS sales_usd,
       ROUND(100.0 * (SUM(net_sales_usd) - SUM(cost_usd)) / SUM(net_sales_usd), 1) AS margin_pct
FROM v
GROUP BY year
ORDER BY year;

-- @Q02 Monthly sales with MoM and YoY --------------------------------------
-- Why: LAG(x, 1) is last month and LAG(x, 12) the same month last year. YoY is safer in
-- retail because it compares like seasons, but see Q12 for a case where it misleads too.
WITH m AS (SELECT year_month, SUM(net_sales_usd) AS sales FROM v GROUP BY year_month)
SELECT year_month, ROUND(sales) AS sales_usd,
       ROUND(100.0 * (sales / LAG(sales) OVER (ORDER BY year_month) - 1), 1)     AS mom_pct,
       ROUND(100.0 * (sales / LAG(sales, 12) OVER (ORDER BY year_month) - 1), 1) AS yoy_pct
FROM m
ORDER BY year_month;

-- @Q03 Top and bottom 10 products in 2025 -----------------------------------
-- Why: two rankings in one pass, then keep both ends. Read the bottom list with care:
-- a low seller may still bring customers in.
WITH p AS (
    SELECT product_name, category, SUM(net_sales_usd) AS sales
    FROM v WHERE year = 2025 GROUP BY product_id
), r AS (
    SELECT *, ROW_NUMBER() OVER (ORDER BY sales DESC) AS best, ROW_NUMBER() OVER (ORDER BY sales) AS worst FROM p
)
SELECT CASE WHEN best <= 10 THEN 'Top' ELSE 'Bottom' END AS list, best AS rank, product_name, category,
       ROUND(sales) AS sales_usd
FROM r WHERE best <= 10 OR worst <= 10
ORDER BY best;

-- @Q04 Category growth and margin -------------------------------------------
-- Why: growth and margin together show where profit is moving, not only sales.
SELECT category,
       ROUND(SUM(CASE WHEN year = 2023 THEN net_sales_usd END)) AS sales_2023,
       ROUND(SUM(CASE WHEN year = 2024 THEN net_sales_usd END)) AS sales_2024,
       ROUND(SUM(CASE WHEN year = 2025 THEN net_sales_usd END)) AS sales_2025,
       ROUND(100.0 * (SUM(CASE WHEN year = 2025 THEN net_sales_usd END)
                    / SUM(CASE WHEN year = 2023 THEN net_sales_usd END) - 1), 1) AS change_2y_pct,
       ROUND(100.0 * (1 - SUM(cost_usd) / SUM(net_sales_usd)), 1) AS margin_pct
FROM v GROUP BY category ORDER BY change_2y_pct DESC;

-- @Q05 How concentrated are sales? -------------------------------------------
-- Why: a running share of the total shows how many products make 80% of sales.
WITH p AS (
    SELECT product_id, SUM(net_sales_usd) AS sales FROM v WHERE year = 2025 GROUP BY product_id
), c AS (
    SELECT sales, SUM(sales) OVER (ORDER BY sales DESC, product_id) / SUM(sales) OVER () AS running,
           ROW_NUMBER() OVER (ORDER BY sales DESC, product_id) AS n
    FROM p
)
SELECT (SELECT COUNT(*) FROM p) AS products,
       MIN(CASE WHEN running >= 0.5 THEN n END) AS products_for_50_pct,
       MIN(CASE WHEN running >= 0.8 THEN n END) AS products_for_80_pct
FROM c;

-- @Q06 Store ranking in 2025 ---------------------------------------------------
-- Why: rank on sales alone and you reward discounting. Margin, discount rate and sales
-- per square metre change the picture. Discount is measured against full price.
SELECT RANK() OVER (ORDER BY SUM(net_sales_usd) DESC) AS sales_rank, store_name, store_type,
       ROUND(SUM(net_sales_usd)) AS sales_usd,
       ROUND(SUM(net_sales_usd) - SUM(cost_usd)) AS gross_profit_usd,
       ROUND(100.0 * (1 - SUM(cost_usd) / SUM(net_sales_usd)), 1) AS margin_pct,
       ROUND(100.0 * SUM(discount_usd) / (SUM(net_sales_usd) + SUM(discount_usd)), 1) AS discount_pct,
       ROUND(SUM(net_sales_usd) / (SELECT size_sqm FROM dim_store x WHERE x.store_id = v.store_id)) AS sales_per_sqm
FROM v WHERE year = 2025
GROUP BY store_id ORDER BY sales_rank;

-- @Q07 Total growth against like-for-like growth -------------------------------
-- Why: opening stores always raises total sales. Like-for-like keeps only stores that
-- were open for the whole of both years, so it shows whether existing stores improve.
WITH y AS (
    SELECT a.year AS year, SUM(CASE WHEN v.year = a.year THEN net_sales_usd END) AS total,
           SUM(CASE WHEN v.year = a.year - 1 THEN net_sales_usd END) AS total_prev,
           SUM(CASE WHEN v.year = a.year     AND open_date <= (a.year - 1) || '-01-01' THEN net_sales_usd END) AS lfl,
           SUM(CASE WHEN v.year = a.year - 1 AND open_date <= (a.year - 1) || '-01-01' THEN net_sales_usd END) AS lfl_prev
    FROM (SELECT 2024 AS year UNION SELECT 2025) a JOIN v ON v.year IN (a.year, a.year - 1)
    GROUP BY a.year
)
SELECT year, ROUND(100.0 * (total / total_prev - 1), 1) AS total_growth_pct,
       ROUND(100.0 * (lfl / lfl_prev - 1), 1) AS like_for_like_pct
FROM y;

-- @Q08 New-store ramp-up --------------------------------------------------------
-- Why: line stores up by months since opening, not by calendar date. Sales are divided by
-- the average mature Express or Standard store in the same month, which removes
-- seasonality and allows for store size. 100 = performs like a mature store.
WITH store_month AS (
    SELECT store_name, store_type, open_date, year_month, SUM(net_sales_usd) AS sales
    FROM v GROUP BY store_id, year_month
), mature AS (
    SELECT store_type, year_month, AVG(sales) AS norm FROM store_month
    WHERE open_date < '2022-10-01' GROUP BY store_type, year_month
), aged AS (
    SELECT s.store_name, 100.0 * s.sales / m.norm AS idx,
           (CAST(substr(s.year_month, 1, 4) AS INTEGER) - CAST(substr(s.open_date, 1, 4) AS INTEGER)) * 12
           + CAST(substr(s.year_month, 6, 2) AS INTEGER) - CAST(substr(s.open_date, 6, 2) AS INTEGER) AS age
    FROM store_month s JOIN mature m ON m.store_type = s.store_type AND m.year_month = s.year_month
    WHERE s.open_date >= '2023-01-01'
)
SELECT store_name,
       ROUND(AVG(CASE WHEN age BETWEEN 1 AND 3   THEN idx END)) AS months_1_3,
       ROUND(AVG(CASE WHEN age BETWEEN 4 AND 6   THEN idx END)) AS months_4_6,
       ROUND(AVG(CASE WHEN age BETWEEN 7 AND 9   THEN idx END)) AS months_7_9,
       ROUND(AVG(CASE WHEN age BETWEEN 10 AND 12 THEN idx END)) AS months_10_12,
       ROUND(AVG(CASE WHEN age BETWEEN 13 AND 18 THEN idx END)) AS months_13_18
FROM aged GROUP BY store_name ORDER BY store_name;

-- @Q09 Basket size and average transaction value ---------------------------------
-- Why: aggregate to the receipt first. Averaging sales lines would give the average
-- line value, which is a common mistake.
WITH r AS (
    SELECT transaction_id, year, store_type, SUM(net_sales_usd) AS value, SUM(quantity) AS items
    FROM v WHERE quantity > 0 GROUP BY transaction_id
)
SELECT store_type, year, COUNT(*) AS receipts, ROUND(AVG(value), 2) AS atv_usd, ROUND(AVG(items), 2) AS items_per_receipt
FROM r GROUP BY store_type, year ORDER BY store_type, year;

-- @Q10 Loyalty members against other shoppers ------------------------------------
-- Why: members spend more per visit, but that does not prove the card causes it. People who
-- already shop often are the ones who join.
WITH r AS (
    SELECT transaction_id, year, member_type, SUM(net_sales_usd) AS value, SUM(quantity) AS items
    FROM v WHERE quantity > 0 GROUP BY transaction_id
)
SELECT year, member_type, COUNT(*) AS receipts,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY year), 1)     AS pct_of_receipts,
       ROUND(100.0 * SUM(value) / SUM(SUM(value)) OVER (PARTITION BY year), 1) AS pct_of_sales,
       ROUND(AVG(value), 2) AS atv_usd, ROUND(AVG(items), 2) AS items_per_receipt
FROM r GROUP BY year, member_type ORDER BY year, member_type;

-- @Q11 Rolling 3-month average -----------------------------------------------------
-- Why: ROWS BETWEEN 2 PRECEDING AND CURRENT ROW smooths holiday peaks. The first two
-- months stay NULL because their window is not complete.
WITH m AS (SELECT year_month, SUM(net_sales_usd) AS sales FROM v GROUP BY year_month)
SELECT year_month, ROUND(sales) AS sales_usd,
       CASE WHEN COUNT(*) OVER w = 3 THEN ROUND(AVG(sales) OVER w) END AS rolling_3m_avg
FROM m WINDOW w AS (ORDER BY year_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)
ORDER BY year_month;

-- @Q12a Holiday effect by area -----------------------------------------------------
-- Why: compare average sales per day with normal days. Splitting the run-up from the
-- holiday, and Phnom Penh from the provinces, shows two opposite effects that a single
-- average would hide. Only stores open since before 2023 are used, to keep stores equal.
WITH day AS (
    SELECT date, CASE WHEN region = 'Phnom Penh' THEN 'Phnom Penh' ELSE 'Provinces' END AS area,
           COALESCE(holiday_season, 'Normal days') AS season,
           CASE WHEN holiday_name IS NOT NULL THEN 'on holiday' WHEN holiday_season IS NOT NULL THEN '7 days before' ELSE '' END AS phase,
           SUM(net_sales_usd) AS sales
    FROM v WHERE open_date < '2023-01-01' GROUP BY date, area
), avg_day AS (
    SELECT area, season, phase, AVG(sales) AS per_day FROM day GROUP BY area, season, phase
)
SELECT area, season, phase, ROUND(per_day) AS sales_per_day,
       ROUND(100.0 * per_day / MAX(CASE WHEN season = 'Normal days' THEN per_day END) OVER (PARTITION BY area) - 100) AS vs_normal_pct
FROM avg_day ORDER BY area, season, phase DESC;

-- @Q12b When YoY misleads: Pchum Ben moves --------------------------------------------
-- Why: Pchum Ben follows the lunar calendar. In 2023 its shopping week fell in October. In
-- 2024 it fell in late September. So September 2024 looks strong and October weak, although
-- nothing changed in the business. Adding the two months together removes the shift.
SELECT CASE WHEN month_no = 9 THEN 'September' ELSE 'October' END AS month,
       ROUND(SUM(CASE WHEN year = 2023 THEN net_sales_usd END)) AS sales_2023,
       ROUND(SUM(CASE WHEN year = 2024 THEN net_sales_usd END)) AS sales_2024,
       ROUND(100.0 * SUM(CASE WHEN year = 2024 THEN net_sales_usd END) / SUM(CASE WHEN year = 2023 THEN net_sales_usd END) - 100, 1) AS yoy_pct
FROM v WHERE month_no IN (9, 10) GROUP BY month_no
UNION ALL
SELECT 'Both months', ROUND(SUM(CASE WHEN year = 2023 THEN net_sales_usd END)), ROUND(SUM(CASE WHEN year = 2024 THEN net_sales_usd END)),
       ROUND(100.0 * SUM(CASE WHEN year = 2024 THEN net_sales_usd END) / SUM(CASE WHEN year = 2023 THEN net_sales_usd END) - 100, 1)
FROM v WHERE month_no IN (9, 10);

-- @Q13 Which region dropped, and when? ----------------------------------------------
-- Why: YoY by region and month, on stores open before 2024, so a new store cannot hide a fall.
SELECT month_no AS month_2025,
       ROUND(100.0 * SUM(CASE WHEN region = 'Phnom Penh' AND year = 2025 THEN net_sales_usd END) / SUM(CASE WHEN region = 'Phnom Penh' AND year = 2024 THEN net_sales_usd END) - 100) AS phnom_penh,
       ROUND(100.0 * SUM(CASE WHEN region = 'Siem Reap'  AND year = 2025 THEN net_sales_usd END) / SUM(CASE WHEN region = 'Siem Reap'  AND year = 2024 THEN net_sales_usd END) - 100) AS siem_reap,
       ROUND(100.0 * SUM(CASE WHEN region = 'Northwest'  AND year = 2025 THEN net_sales_usd END) / SUM(CASE WHEN region = 'Northwest'  AND year = 2024 THEN net_sales_usd END) - 100) AS northwest,
       ROUND(100.0 * SUM(CASE WHEN region = 'Coast'      AND year = 2025 THEN net_sales_usd END) / SUM(CASE WHEN region = 'Coast'      AND year = 2024 THEN net_sales_usd END) - 100) AS coast,
       ROUND(100.0 * SUM(CASE WHEN region = 'Southeast'  AND year = 2025 THEN net_sales_usd END) / SUM(CASE WHEN region = 'Southeast'  AND year = 2024 THEN net_sales_usd END) - 100) AS southeast
FROM v WHERE year IN (2024, 2025) AND open_date < '2024-01-01'
GROUP BY month_no ORDER BY month_no;

-- @Q14 Break the drop into its parts -------------------------------------------------
-- Why: sales = receipts x items per receipt x price per item. Seeing which part moved
-- separates "fewer customers" from "customers buying less" from "lower prices".
-- June to August is used because those are full months inside the drop.
SELECT year, COUNT(DISTINCT transaction_id) AS receipts,
       ROUND(1.0 * SUM(quantity) / COUNT(DISTINCT transaction_id), 2) AS items_per_receipt,
       ROUND(SUM(net_sales_usd) / SUM(quantity), 2) AS price_per_item,
       ROUND(SUM(net_sales_usd)) AS sales_usd
FROM v WHERE region = 'Siem Reap' AND month_no BETWEEN 6 AND 8 AND quantity > 0
GROUP BY year ORDER BY year;

-- @Q15a Which categories explain the drop? ---------------------------------------------
-- Why: compare the change with the other regions. Three categories collapse, and only here.
-- All three need refrigeration.
SELECT category,
       ROUND(SUM(CASE WHEN region = 'Siem Reap' AND year = 2024 THEN net_sales_usd END)) AS sr_2024,
       ROUND(SUM(CASE WHEN region = 'Siem Reap' AND year = 2025 THEN net_sales_usd END)) AS sr_2025,
       ROUND(100.0 * SUM(CASE WHEN region = 'Siem Reap' AND year = 2025 THEN net_sales_usd END)
                   / SUM(CASE WHEN region = 'Siem Reap' AND year = 2024 THEN net_sales_usd END) - 100) AS siem_reap_yoy_pct,
       ROUND(100.0 * SUM(CASE WHEN region <> 'Siem Reap' AND year = 2025 THEN net_sales_usd END)
                   / SUM(CASE WHEN region <> 'Siem Reap' AND year = 2024 THEN net_sales_usd END) - 100) AS other_regions_yoy_pct
FROM v WHERE year IN (2024, 2025) AND month_no BETWEEN 6 AND 8 AND open_date < '2024-01-01'
GROUP BY category ORDER BY siem_reap_yoy_pct;

-- @Q15b Weak demand, or empty shelves? ---------------------------------------------------
-- Why: if demand fell, sales would slide gradually. If products were missing, sales stop
-- and restart suddenly. Weekly item counts show a cliff in the week of 12 May and a
-- full return in the week of 1 September: the shape of a supply problem.
SELECT date(date, 'weekday 1', '-7 days') AS week_start,
       SUM(CASE WHEN category IN ('Beverages', 'Dairy and chilled', 'Ready-to-eat') THEN quantity ELSE 0 END) AS cold_items,
       SUM(CASE WHEN category NOT IN ('Beverages', 'Dairy and chilled', 'Ready-to-eat') THEN quantity ELSE 0 END) AS other_items
FROM v
WHERE region = 'Siem Reap' AND quantity > 0 AND date BETWEEN '2025-04-22' AND '2025-09-29'
GROUP BY week_start ORDER BY week_start;
