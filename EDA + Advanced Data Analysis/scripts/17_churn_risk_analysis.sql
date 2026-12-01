/*
===============================================================================
Churn Risk Based on Each Customer's Own Purchase Rhythm
===============================================================================
Purpose:
    - A fixed rule like "no order in 90 days = churned" treats every customer
      the same. Here every repeat customer is compared with THEIR OWN typical
      gap between orders:

          overdue_ratio = days since last order / customer's average gap

      ratio <= 1.5  -> Active        (buying on schedule)
      ratio <= 3    -> Cooling Down  (late - nudge them)
      ratio  > 3    -> At Risk       (well past their normal rhythm)

    - One-time buyers have no rhythm yet, so they are judged on days since
      their only order (<= 180 days 'New - Watch', else 'Lapsed One-Timer').
    - Every customer also gets avg_order_value: the expected value of the
      NEXT order, i.e. what we lose per customer who does not come back.

    "Today" = the last order date in the data (as_of_date).

SQL Functions Used:
    - LAG() OVER (PARTITION BY ... ORDER BY ...) for inter-purchase gaps
    - CTEs, CASE, window aggregates
===============================================================================
*/

DROP VIEW IF EXISTS gold.report_customer_churn_risk;

CREATE VIEW gold.report_customer_churn_risk AS
WITH as_of AS (
    SELECT MAX(order_date) AS as_of_date FROM gold.fact_sales
),
order_dates AS (            -- one row per customer per distinct order day
    SELECT
        customer_key,
        order_date,
        SUM(sales_amount) AS order_value
    FROM gold.fact_sales
    WHERE order_date IS NOT NULL
    GROUP BY customer_key, order_date
),
gaps AS (
    SELECT
        od.*,
        order_date - LAG(order_date) OVER (PARTITION BY customer_key ORDER BY order_date) AS gap_days
    FROM order_dates od
),
customer_rhythm AS (
    SELECT
        g.customer_key,
        COUNT(*)                         AS purchase_days,
        MIN(g.order_date)                AS first_order_date,
        MAX(g.order_date)                AS last_order_date,
        SUM(g.order_value)               AS total_sales,
        ROUND(AVG(g.gap_days), 1)        AS avg_gap_days,       -- NULL for one-time buyers
        a.as_of_date - MAX(g.order_date) AS days_since_last
    FROM gaps g
    CROSS JOIN as_of a
    GROUP BY g.customer_key, a.as_of_date
)
SELECT
    r.customer_key,
    c.customer_number,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.country,
    r.purchase_days,
    r.first_order_date,
    r.last_order_date,
    r.total_sales,
    r.avg_gap_days,
    r.days_since_last,
    ROUND(r.days_since_last / NULLIF(r.avg_gap_days, 0), 2) AS overdue_ratio,
    CASE
        WHEN r.avg_gap_days IS NULL AND r.days_since_last <= 180 THEN 'New - Watch'
        WHEN r.avg_gap_days IS NULL                              THEN 'Lapsed One-Timer'
        WHEN r.days_since_last <= 1.5 * r.avg_gap_days           THEN 'Active'
        WHEN r.days_since_last <= 3   * r.avg_gap_days           THEN 'Cooling Down'
        ELSE 'At Risk'
    END AS churn_status,
    ROUND(r.total_sales::NUMERIC / r.purchase_days, 2) AS avg_order_value
FROM customer_rhythm r
LEFT JOIN gold.dim_customers c
    ON c.customer_key = r.customer_key;


-- =============================================================================
-- Example 1: churn status overview with revenue at stake
-- =============================================================================
SELECT
    churn_status,
    COUNT(*)                                            AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)  AS pct_customers,
    SUM(total_sales)                                    AS lifetime_sales,
    ROUND(AVG(avg_order_value), 2)                      AS avg_order_value,
    ROUND(AVG(days_since_last))                         AS avg_days_since_last
FROM gold.report_customer_churn_risk
GROUP BY churn_status
ORDER BY customers DESC;

-- =============================================================================
-- Example 2: top 20 most valuable at-risk customers to win back first
-- =============================================================================
SELECT customer_name, country, purchase_days, avg_gap_days, days_since_last,
       overdue_ratio, total_sales, avg_order_value
FROM gold.report_customer_churn_risk
WHERE churn_status IN ('At Risk', 'Cooling Down')
ORDER BY total_sales DESC, overdue_ratio DESC
LIMIT 20;
