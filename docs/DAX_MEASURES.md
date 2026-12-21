# DAX measures

Add these to an empty table called `_Measures`, in this order. The model must match [star_schema.md](star_schema.md).

## 1. Sales and margin
```dax
Total Sales = SUM ( fact_sales[net_sales_usd] )
```
```dax
Gross Profit = [Total Sales] - SUM ( fact_sales[cost_usd] )
```
```dax
Gross Margin % = DIVIDE ( [Gross Profit], [Total Sales] )
```
```dax
Discount % =
DIVIDE ( SUM ( fact_sales[discount_usd] ), [Total Sales] + SUM ( fact_sales[discount_usd] ) )
```
Discount as a share of the full price. `Total Sales` is already after discount, so the discount is added back below the line.

## 2. Receipts and baskets
```dax
Receipts =
CALCULATE ( DISTINCTCOUNT ( fact_sales[transaction_id] ), fact_sales[quantity] > 0 )
```
Returns have their own receipt number, so they are left out.
```dax
Average Transaction Value =
DIVIDE ( CALCULATE ( [Total Sales], fact_sales[quantity] > 0 ), [Receipts] )
```
```dax
Items per Receipt =
DIVIDE ( CALCULATE ( SUM ( fact_sales[quantity] ), fact_sales[quantity] > 0 ), [Receipts] )
```
```dax
Sales per Day = DIVIDE ( [Total Sales], DISTINCTCOUNT ( fact_sales[date] ) )
```
Use this to compare periods of different length, such as holidays and normal days.

## 3. Growth
```dax
Sales Last Year = CALCULATE ( [Total Sales], SAMEPERIODLASTYEAR ( dim_date[date] ) )
```
```dax
Sales YoY % = DIVIDE ( [Total Sales] - [Sales Last Year], [Sales Last Year] )
```
```dax
Sales Last Month = CALCULATE ( [Total Sales], DATEADD ( dim_date[date], -1, MONTH ) )
```
```dax
Sales MoM % = DIVIDE ( [Total Sales] - [Sales Last Month], [Sales Last Month] )
```
```dax
Sales YTD = TOTALYTD ( [Total Sales], dim_date[date] )
```
```dax
Sales Rolling 3M Avg =
VAR LastDay = MAX ( dim_date[date] )
VAR Window = DATESINPERIOD ( dim_date[date], LastDay, -3, MONTH )
VAR Months = CALCULATE ( DISTINCTCOUNT ( dim_date[year_month] ), Window )
RETURN
    IF ( Months = 3, DIVIDE ( CALCULATE ( [Total Sales], Window ), 3 ) )
```
Use with months on the axis. The `IF` hides the first two months, where the window is not complete.

## 4. Like-for-like growth
```dax
LFL Sales =
VAR PreviousStart = CALCULATE ( MIN ( dim_date[date] ), SAMEPERIODLASTYEAR ( dim_date[date] ) )
RETURN
    CALCULATE ( [Total Sales], KEEPFILTERS ( dim_store[open_date] <= PreviousStart ) )
```
Sales from stores already open at the start of the same period last year. `KEEPFILTERS` respects a store filter chosen by the user.
```dax
LFL Sales Last Year =
VAR PreviousStart = CALCULATE ( MIN ( dim_date[date] ), SAMEPERIODLASTYEAR ( dim_date[date] ) )
RETURN
    CALCULATE (
        [Total Sales],
        SAMEPERIODLASTYEAR ( dim_date[date] ),
        KEEPFILTERS ( dim_store[open_date] <= PreviousStart )
    )
```
```dax
LFL Growth % = DIVIDE ( [LFL Sales] - [LFL Sales Last Year], [LFL Sales Last Year] )
```

## 5. Shares and ranks
```dax
% of Total Sales = DIVIDE ( [Total Sales], CALCULATE ( [Total Sales], ALLSELECTED () ) )
```
The share of everything currently selected on the page.
```dax
Product Rank =
IF (
    HASONEVALUE ( dim_product[product_name] ),
    RANKX ( ALLSELECTED ( dim_product[product_name] ), [Total Sales],, DESC, DENSE )
)
```
```dax
Store Rank =
IF (
    HASONEVALUE ( dim_store[store_name] ),
    RANKX ( ALLSELECTED ( dim_store[store_name] ), [Total Sales],, DESC, DENSE )
)
```
```dax
Loyalty Share of Sales % =
DIVIDE ( CALCULATE ( [Total Sales], dim_customer[member_type] = "Loyalty" ), [Total Sales] )
```

## 6. Stores and holidays
```dax
Sales per Sqm = DIVIDE ( [Total Sales], SUM ( dim_store[size_sqm] ) )
```
Compare full years only. A store that opened mid-year looks weak for that reason alone.
```dax
Normal Sales per Day =
CALCULATE ( [Sales per Day], REMOVEFILTERS ( dim_date[holiday_season], dim_date[holiday_name] ), dim_date[holiday_season] = BLANK () )
```
```dax
Holiday Uplift % = DIVIDE ( [Sales per Day] - [Normal Sales per Day], [Normal Sales per Day] )
```
Put `holiday_season` on the rows. If empty values load as empty text, replace them with *null* in Power Query first.

## Check your numbers
With no filters, `Total Sales` should be about **352,900**. For 2025, `Total Sales` should match your SQL answer to Q01.
