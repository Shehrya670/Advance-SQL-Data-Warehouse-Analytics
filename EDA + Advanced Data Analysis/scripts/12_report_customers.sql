/*
===============================================================================
Customer Report
===============================================================================
Purpose:
    - This report consolidates key customer metrics and behaviors

Highlights:
    1. Gathers essential fields such as names, ages, and transaction details.
    2. Segments customers into categories (VIP, Regular, New) and age groups.
    3. Aggregates customer-level metrics:
       - total orders
       - total sales
       - total quantity purchased
       - total products
       - lifespan (in months)
    4. Calculates valuable KPIs:
       - recency (months since last order)
       - average order value
       - average monthly spend

Notes:
    - Recency is measured against the LAST ORDER DATE IN THE DATA (as_of_date),
      not CURRENT_DATE. The dataset ends in 2014, so measuring from "today"
      gives every customer a recency of ~150 months, which is meaningless.
    - Customers without a birthdate are grouped as 'Unknown' (previously they
      fell into '50 and above').
===============================================================================
*/

-- =============================================================================
-- Create Report: gold.report_customers
-- =============================================================================
DROP VIEW IF EXISTS gold.report_customers;

CREATE VIEW gold.report_customers AS

WITH as_of AS (
    SELECT MAX(order_date) AS as_of_date FROM gold.fact_sales
),
base_query AS (
/*---------------------------------------------------------------------------
1) Base Query: Retrieves core columns from tables
---------------------------------------------------------------------------*/
SELECT
    f.order_number,
    f.product_key,
    f.order_date,
    f.sales_amount,
    f.quantity,
    c.customer_key,
    c.customer_number,
    CONCAT(c.first_name, ' ', c.last_name)               AS customer_name,
    EXTRACT(YEAR FROM AGE(CURRENT_DATE, c.birthdate))::INT AS age
FROM gold.fact_sales f
LEFT JOIN gold.dim_customers c
    ON c.customer_key = f.customer_key
WHERE f.order_date IS NOT NULL
),
customer_aggregation AS (
/*---------------------------------------------------------------------------
2) Customer Aggregations: Summarizes key metrics at the customer level
---------------------------------------------------------------------------*/
SELECT
    customer_key,
    customer_number,
    customer_name,
    age,
    COUNT(DISTINCT order_number) AS total_orders,
    SUM(sales_amount)            AS total_sales,
    SUM(quantity)                AS total_quantity,
    COUNT(DISTINCT product_key)  AS total_products,
    MAX(order_date)              AS last_order_date,
    (EXTRACT(YEAR  FROM AGE(MAX(order_date), MIN(order_date))) * 12 +
     EXTRACT(MONTH FROM AGE(MAX(order_date), MIN(order_date))))::INT AS lifespan
FROM base_query
GROUP BY
    customer_key,
    customer_number,
    customer_name,
    age
)
SELECT
    ca.customer_key,
    ca.customer_number,
    ca.customer_name,
    ca.age,
    CASE
        WHEN ca.age IS NULL           THEN 'Unknown'
        WHEN ca.age < 20              THEN 'Under 20'
        WHEN ca.age BETWEEN 20 AND 29 THEN '20-29'
        WHEN ca.age BETWEEN 30 AND 39 THEN '30-39'
        WHEN ca.age BETWEEN 40 AND 49 THEN '40-49'
        ELSE '50 and above'
    END AS age_group,
    CASE
        WHEN ca.lifespan >= 12 AND ca.total_sales > 5000  THEN 'VIP'
        WHEN ca.lifespan >= 12 AND ca.total_sales <= 5000 THEN 'Regular'
        ELSE 'New'
    END AS customer_segment,
    ca.last_order_date,
    (EXTRACT(YEAR  FROM AGE(a.as_of_date, ca.last_order_date)) * 12 +
     EXTRACT(MONTH FROM AGE(a.as_of_date, ca.last_order_date)))::INT AS recency,
    ca.total_orders,
    ca.total_sales,
    ca.total_quantity,
    ca.total_products,   -- (a missing comma here used to rename this column to "lifespan")
    ca.lifespan,
    -- Average order value (AOV)
    ROUND(ca.total_sales::NUMERIC / NULLIF(ca.total_orders, 0), 2) AS avg_order_value,
    -- Average monthly spend
    CASE WHEN ca.lifespan = 0 THEN ca.total_sales::NUMERIC
         ELSE ROUND(ca.total_sales::NUMERIC / ca.lifespan, 2)
    END AS avg_monthly_spend
FROM customer_aggregation ca
CROSS JOIN as_of a;
