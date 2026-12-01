/*
===============================================================================
Market Basket Analysis (Product Affinity) - pure SQL
===============================================================================
Purpose:
    - Find which products are bought TOGETHER in the same order
      ("customers who bought X also bought Y") for cross-sell, bundles and
      store / website placement.

Metrics (for a product pair A, B):
    support     = orders containing A and B / all orders
    confidence  = orders containing A and B / orders containing A
                  ("if a basket has A, how likely is B?")
    lift        = confidence(A->B) / P(B)
                  > 1  -> bought together MORE than chance (real affinity)
                  = 1  -> independent
                  < 1  -> rarely together (substitutes)

SQL Functions Used:
    - Self-join on order_number, CTEs, ratio arithmetic
===============================================================================
*/

DROP VIEW IF EXISTS gold.report_product_affinity;

CREATE VIEW gold.report_product_affinity AS
WITH order_items AS (
    SELECT DISTINCT order_number, product_key
    FROM gold.fact_sales
),
total_orders AS (
    SELECT COUNT(DISTINCT order_number)::NUMERIC AS n FROM order_items
),
item_orders AS (
    SELECT product_key, COUNT(*) AS orders_with_item
    FROM order_items
    GROUP BY product_key
),
pairs AS (
    SELECT
        a.product_key AS product_a,
        b.product_key AS product_b,
        COUNT(*)      AS orders_together
    FROM order_items a
    JOIN order_items b
        ON  a.order_number = b.order_number
        AND a.product_key  < b.product_key      -- each unordered pair once
    GROUP BY a.product_key, b.product_key
    HAVING COUNT(*) >= 30                       -- minimum support threshold
)
SELECT
    pa.product_name                                              AS product_a,
    pa.subcategory                                               AS subcategory_a,
    pb.product_name                                              AS product_b,
    pb.subcategory                                               AS subcategory_b,
    p.orders_together,
    ROUND(100 * p.orders_together / t.n, 3)                       AS support_pct,
    ROUND(100.0 * p.orders_together / ia.orders_with_item, 1)     AS confidence_a_to_b_pct,
    ROUND(100.0 * p.orders_together / ib.orders_with_item, 1)     AS confidence_b_to_a_pct,
    ROUND(p.orders_together * t.n / (ia.orders_with_item * ib.orders_with_item), 2) AS lift
FROM pairs p
CROSS JOIN total_orders t
JOIN item_orders ia ON ia.product_key = p.product_a
JOIN item_orders ib ON ib.product_key = p.product_b
JOIN gold.dim_products pa ON pa.product_key = p.product_a
JOIN gold.dim_products pb ON pb.product_key = p.product_b;


-- =============================================================================
-- Example 1: strongest product pairs (real affinity, not just popular items)
-- =============================================================================
SELECT product_a, product_b, orders_together, confidence_a_to_b_pct, lift
FROM gold.report_product_affinity
WHERE lift > 1
ORDER BY lift DESC, orders_together DESC
LIMIT 15;

-- =============================================================================
-- Example 2: subcategory-level affinity - easier to act on for merchandising
-- "When a basket contains a <subcategory A>, how often does it also contain a
--  <subcategory B>?"
-- =============================================================================
WITH order_subcats AS (
    SELECT DISTINCT f.order_number, p.subcategory
    FROM gold.fact_sales f
    JOIN gold.dim_products p ON p.product_key = f.product_key
    WHERE p.subcategory IS NOT NULL
),
n AS (SELECT COUNT(DISTINCT order_number)::NUMERIC AS n FROM order_subcats),
freq AS (SELECT subcategory, COUNT(*) AS cnt FROM order_subcats GROUP BY subcategory)
SELECT
    a.subcategory AS if_basket_has,
    b.subcategory AS also_contains,
    COUNT(*)      AS orders_together,
    ROUND(100.0 * COUNT(*) / fa.cnt, 1)                       AS confidence_pct,
    ROUND(COUNT(*) * MAX(n.n) / (fa.cnt * fb.cnt), 2)          AS lift
FROM order_subcats a
JOIN order_subcats b ON a.order_number = b.order_number AND a.subcategory <> b.subcategory
JOIN freq fa ON fa.subcategory = a.subcategory
JOIN freq fb ON fb.subcategory = b.subcategory
CROSS JOIN n
GROUP BY a.subcategory, b.subcategory, fa.cnt, fb.cnt
HAVING COUNT(*) >= 100
ORDER BY confidence_pct DESC
LIMIT 15;
