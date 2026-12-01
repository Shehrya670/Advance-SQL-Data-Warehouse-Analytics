/*
===============================================================================
Cohort Retention Analysis
===============================================================================
Purpose:
    - Group customers by the month of their FIRST purchase (acquisition cohort)
      and track what share of each cohort comes back in later months.
    - Answers: "Are newer customers more loyal than older ones?" and
      "How quickly do we lose customers after their first order?"

SQL Functions Used:
    - DATE_TRUNC(), AGE(), FIRST_VALUE() OVER(), conditional aggregation (FILTER)
===============================================================================
*/

DROP VIEW IF EXISTS gold.report_cohort_retention;

CREATE VIEW gold.report_cohort_retention AS
WITH first_purchase AS (
    SELECT
        customer_key,
        DATE_TRUNC('month', MIN(order_date))::DATE AS cohort_month
    FROM gold.fact_sales
    WHERE order_date IS NOT NULL
    GROUP BY customer_key
),
activity AS (
    SELECT DISTINCT
        customer_key,
        DATE_TRUNC('month', order_date)::DATE AS activity_month
    FROM gold.fact_sales
    WHERE order_date IS NOT NULL
),
cohort_activity AS (
    SELECT
        fp.cohort_month,
        (EXTRACT(YEAR  FROM AGE(a.activity_month, fp.cohort_month)) * 12 +
         EXTRACT(MONTH FROM AGE(a.activity_month, fp.cohort_month)))::INT AS months_since_first,
        COUNT(*) AS active_customers
    FROM first_purchase fp
    JOIN activity a
        ON a.customer_key = fp.customer_key
    GROUP BY 1, 2
)
SELECT
    cohort_month,
    months_since_first,
    active_customers,
    FIRST_VALUE(active_customers) OVER w                                AS cohort_size,
    ROUND(100.0 * active_customers / FIRST_VALUE(active_customers) OVER w, 2) AS retention_pct
FROM cohort_activity
WINDOW w AS (PARTITION BY cohort_month ORDER BY months_since_first);


-- =============================================================================
-- Example 1: classic retention matrix (quarterly cohorts)
-- % of the cohort's customers (counted once each) who bought again in that
-- window after their first purchase month. NULL = window not over yet.
-- =============================================================================
WITH as_of AS (
    SELECT DATE_TRUNC('month', MAX(order_date))::DATE AS last_month FROM gold.fact_sales
),
first_purchase AS (
    SELECT customer_key, DATE_TRUNC('month', MIN(order_date))::DATE AS cohort_month
    FROM gold.fact_sales
    WHERE order_date IS NOT NULL
    GROUP BY customer_key
),
activity AS (
    SELECT DISTINCT
        f.customer_key,
        DATE_TRUNC('quarter', fp.cohort_month)::DATE AS cohort_quarter,
        (EXTRACT(YEAR  FROM AGE(DATE_TRUNC('month', f.order_date), fp.cohort_month)) * 12 +
         EXTRACT(MONTH FROM AGE(DATE_TRUNC('month', f.order_date), fp.cohort_month)))::INT AS m
    FROM gold.fact_sales f
    JOIN first_purchase fp ON fp.customer_key = f.customer_key
    WHERE f.order_date IS NOT NULL
)
SELECT
    cohort_quarter,
    COUNT(DISTINCT customer_key) AS customers,
    CASE WHEN cohort_quarter + INTERVAL '5 months'  <= last_month THEN
        ROUND(100.0 * COUNT(DISTINCT customer_key) FILTER (WHERE m BETWEEN 1 AND 3)   / COUNT(DISTINCT customer_key), 1) END AS "m1-3 %",
    CASE WHEN cohort_quarter + INTERVAL '8 months'  <= last_month THEN
        ROUND(100.0 * COUNT(DISTINCT customer_key) FILTER (WHERE m BETWEEN 4 AND 6)   / COUNT(DISTINCT customer_key), 1) END AS "m4-6 %",
    CASE WHEN cohort_quarter + INTERVAL '14 months' <= last_month THEN
        ROUND(100.0 * COUNT(DISTINCT customer_key) FILTER (WHERE m BETWEEN 7 AND 12)  / COUNT(DISTINCT customer_key), 1) END AS "m7-12 %",
    CASE WHEN cohort_quarter + INTERVAL '26 months' <= last_month THEN
        ROUND(100.0 * COUNT(DISTINCT customer_key) FILTER (WHERE m BETWEEN 13 AND 24) / COUNT(DISTINCT customer_key), 1) END AS "m13-24 %"
FROM activity
CROSS JOIN as_of
GROUP BY cohort_quarter, last_month
ORDER BY cohort_quarter;

-- =============================================================================
-- Example 2: how many customers EVER return after their first purchase month?
-- =============================================================================
SELECT
    COUNT(*)                                                   AS customers,
    COUNT(*) FILTER (WHERE returned)                           AS returned_customers,
    ROUND(100.0 * COUNT(*) FILTER (WHERE returned) / COUNT(*), 1) AS repeat_rate_pct
FROM (
    SELECT customer_key,
           COUNT(DISTINCT DATE_TRUNC('month', order_date)) > 1 AS returned
    FROM gold.fact_sales
    WHERE order_date IS NOT NULL
    GROUP BY customer_key
) AS c;
