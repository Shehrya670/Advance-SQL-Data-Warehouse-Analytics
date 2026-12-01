/*
===============================================================================
Pareto (80/20) & ABC Classification
===============================================================================
Purpose:
    - Classify products into A / B / C classes by their cumulative share of
      revenue (inventory & assortment prioritisation):
          A -> top products making up the first 80% of revenue
          B -> the next 15% (80-95%)
          C -> the long tail (last 5%)
    - Test the Pareto principle on customers: what share of customers
      generates 80% of revenue?

SQL Functions Used:
    - SUM() OVER (ORDER BY ... ROWS UNBOUNDED PRECEDING) running totals
    - ROW_NUMBER(), COUNT() OVER ()
===============================================================================
*/

DROP VIEW IF EXISTS gold.report_product_abc;

CREATE VIEW gold.report_product_abc AS
WITH product_revenue AS (
    SELECT
        p.product_key,
        p.product_name,
        p.category,
        p.subcategory,
        SUM(f.sales_amount) AS revenue,
        SUM(f.quantity)     AS units
    FROM gold.fact_sales f
    JOIN gold.dim_products p ON p.product_key = f.product_key
    GROUP BY p.product_key, p.product_name, p.category, p.subcategory
),
running AS (
    SELECT
        pr.*,
        ROW_NUMBER() OVER (ORDER BY revenue DESC, product_key)                AS revenue_rank,
        ROUND(100.0 * revenue / SUM(revenue) OVER (), 2)                     AS revenue_share_pct,
        -- share of revenue accumulated BEFORE this product
        COALESCE(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC, product_key
                         ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING)
                 / SUM(revenue) OVER (), 0)                                  AS cum_share_before
    FROM product_revenue pr
)
SELECT
    product_key,
    product_name,
    category,
    subcategory,
    revenue,
    units,
    revenue_rank,
    revenue_share_pct,
    ROUND(cum_share_before + revenue_share_pct, 2) AS cumulative_share_pct,
    CASE
        WHEN cum_share_before < 80 THEN 'A'
        WHEN cum_share_before < 95 THEN 'B'
        ELSE 'C'
    END AS abc_class
FROM running;


-- =============================================================================
-- Example 1: ABC summary
-- =============================================================================
SELECT
    abc_class,
    COUNT(*)                                                    AS products,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)          AS pct_of_products,
    SUM(revenue)                                                AS revenue,
    ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1)  AS pct_of_revenue,
    STRING_AGG(DISTINCT category, ', ')                         AS categories
FROM gold.report_product_abc
GROUP BY abc_class
ORDER BY abc_class;

-- =============================================================================
-- Example 2: Pareto test on customers - % of customers producing 80% of revenue
-- =============================================================================
WITH customer_revenue AS (
    SELECT customer_key, SUM(sales_amount) AS revenue
    FROM gold.fact_sales
    GROUP BY customer_key
),
ranked AS (
    SELECT
        revenue,
        ROW_NUMBER() OVER (ORDER BY revenue DESC, customer_key)            AS rn,
        COUNT(*) OVER ()                                                   AS total_customers,
        SUM(revenue) OVER (ORDER BY revenue DESC, customer_key)            AS running_revenue,
        SUM(revenue) OVER ()                                               AS total_revenue
    FROM customer_revenue
)
SELECT
    MIN(rn)                                          AS customers_for_80pct_revenue,
    MAX(total_customers)                             AS total_customers,
    ROUND(100.0 * MIN(rn) / MAX(total_customers), 1) AS pct_of_customers
FROM ranked
WHERE running_revenue >= 0.8 * total_revenue;
