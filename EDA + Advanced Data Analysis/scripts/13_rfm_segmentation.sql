/*
===============================================================================
RFM Segmentation (Recency · Frequency · Monetary)
===============================================================================
Purpose:
    - Score every customer 1-5 on how RECENTLY they bought, how OFTEN they buy
      and how MUCH they spend, then map the scores to actionable marketing
      segments (Champions, At Risk, Hibernating, ...).
    - Goes beyond the simple VIP / Regular / New split in 12_report_customers.

Scoring design (why not plain NTILE for everything?):
    - Recency & Monetary are continuous -> quintiles with NTILE(5).
    - Frequency is extremely skewed in this data (63% of customers ordered
      once, ~90% at most twice). NTILE would give customers with the SAME
      number of orders DIFFERENT scores, so frequency uses fixed business
      thresholds instead: 1 / 2 / 3 / 4-5 / 6+ orders.
    - Recency is measured against the last date in the data (as_of_date).

SQL Functions Used:
    - NTILE(), window functions, CTEs, CASE mapping
===============================================================================
*/

DROP VIEW IF EXISTS gold.report_customer_rfm;

CREATE VIEW gold.report_customer_rfm AS
WITH as_of AS (
    SELECT MAX(order_date) AS as_of_date FROM gold.fact_sales
),
customer_metrics AS (
    SELECT
        f.customer_key,
        a.as_of_date - MAX(f.order_date)   AS recency_days,
        COUNT(DISTINCT f.order_number)     AS frequency,
        SUM(f.sales_amount)                AS monetary
    FROM gold.fact_sales f
    CROSS JOIN as_of a
    WHERE f.order_date IS NOT NULL
    GROUP BY f.customer_key, a.as_of_date
),
scored AS (
    SELECT
        cm.*,
        NTILE(5) OVER (ORDER BY recency_days DESC, customer_key) AS r_score, -- 5 = most recent
        CASE
            WHEN frequency >= 6 THEN 5
            WHEN frequency >= 4 THEN 4
            WHEN frequency  = 3 THEN 3
            WHEN frequency  = 2 THEN 2
            ELSE 1
        END                                                       AS f_score,
        NTILE(5) OVER (ORDER BY monetary, customer_key)            AS m_score  -- 5 = top spenders
    FROM customer_metrics cm
)
SELECT
    s.customer_key,
    c.customer_number,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.country,
    s.recency_days,
    s.frequency,
    s.monetary,
    s.r_score,
    s.f_score,
    s.m_score,
    CONCAT(s.r_score, s.f_score, s.m_score) AS rfm_code,
    CASE
        WHEN s.r_score >= 4 AND s.f_score >= 3 AND s.m_score >= 4 THEN 'Champions'
        WHEN s.r_score >= 3 AND s.f_score >= 3                     THEN 'Loyal Customers'
        WHEN s.r_score >= 4 AND s.f_score  = 2                     THEN 'Potential Loyalists'
        WHEN s.r_score >= 4 AND s.f_score  = 1                     THEN 'New Customers'
        WHEN s.r_score  = 3 AND s.f_score <= 2                     THEN 'Need Attention'
        WHEN s.r_score <= 2 AND s.f_score >= 3 AND s.m_score >= 4  THEN 'Cannot Lose Them'
        WHEN s.r_score <= 2 AND s.f_score >= 2                     THEN 'At Risk'
        WHEN s.r_score  = 2                                        THEN 'Hibernating'
        ELSE 'Lost'
    END AS rfm_segment
FROM scored s
LEFT JOIN gold.dim_customers c
    ON c.customer_key = s.customer_key;


-- =============================================================================
-- Example: segment summary - where is the revenue, and who needs action?
-- =============================================================================
SELECT
    rfm_segment,
    COUNT(*)                                                       AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)             AS pct_customers,
    SUM(monetary)                                                  AS revenue,
    ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1)   AS pct_revenue,
    ROUND(AVG(recency_days))                                       AS avg_recency_days,
    ROUND(AVG(frequency), 2)                                       AS avg_orders
FROM gold.report_customer_rfm
GROUP BY rfm_segment
ORDER BY revenue DESC;
