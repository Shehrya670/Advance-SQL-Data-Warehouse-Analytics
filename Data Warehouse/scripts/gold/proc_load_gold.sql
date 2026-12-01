/*
===============================================================================
Stored Procedure: Load Gold Layer (Silver -> Gold)
===============================================================================
Script Purpose:
    Builds the star schema from the silver layer:
        - gold.dim_customers : CRM customers enriched with ERP gender,
                               birthdate and country
        - gold.dim_products  : current product versions + ERP categories
        - gold.fact_sales    : sales lines linked to both dimensions
    Actions Performed:
        - Truncates the gold tables.
        - Assigns surrogate keys (deterministic order: customer id /
          product start date + key), inserts the data, refreshes statistics.
        - Logs row counts / durations into etl.load_log.
        - Re-raises any error, so a failed load can never look successful.

    Report views built on these tables (EDA scripts 12-17) stay valid across
    reloads, because the tables are truncated and refilled, not dropped.

Parameters:
    None.

Usage Example:
    CALL gold.load_gold();
===============================================================================
*/

CREATE OR REPLACE PROCEDURE gold.load_gold()
LANGUAGE plpgsql
AS $$
DECLARE
    v_batch_id    UUID        := gen_random_uuid();
    v_batch_start TIMESTAMPTZ := clock_timestamp();
    v_start       TIMESTAMPTZ;
BEGIN
    RAISE NOTICE '================================================';
    RAISE NOTICE 'Loading Gold Layer (batch %)', v_batch_id;
    RAISE NOTICE '================================================';

    TRUNCATE TABLE gold.fact_sales, gold.dim_customers, gold.dim_products;

    -- -------------------------------------------------------------------------
    -- gold.dim_customers
    -- -------------------------------------------------------------------------
    v_start := clock_timestamp();
    INSERT INTO gold.dim_customers (
        customer_key, customer_id, customer_number, first_name, last_name,
        country, marital_status, gender, birthdate, create_date
    )
    SELECT
        ROW_NUMBER() OVER (ORDER BY ci.cst_id) AS customer_key,
        ci.cst_id,
        ci.cst_key,
        ci.cst_firstname,
        ci.cst_lastname,
        COALESCE(la.cntry, 'n/a'),            -- customers missing from ERP location data
        ci.cst_marital_status,
        CASE
            WHEN ci.cst_gndr <> 'n/a' THEN ci.cst_gndr  -- CRM is the primary source for gender
            ELSE COALESCE(ca.gen, 'n/a')               -- fallback to ERP data
        END,
        ca.bdate,
        ci.cst_create_date
    FROM silver.crm_cust_info ci
    LEFT JOIN silver.erp_cust_az12 ca ON ci.cst_key = ca.cid
    LEFT JOIN silver.erp_loc_a101  la ON ci.cst_key = la.cid;
    CALL etl.log_table(v_batch_id, 'gold', 'gold.dim_customers', v_start);

    -- -------------------------------------------------------------------------
    -- gold.dim_products
    -- -------------------------------------------------------------------------
    v_start := clock_timestamp();
    INSERT INTO gold.dim_products (
        product_key, product_id, product_number, product_name, category_id,
        category, subcategory, maintenance, cost, product_line, start_date
    )
    SELECT
        ROW_NUMBER() OVER (ORDER BY pn.prd_start_dt, pn.prd_key) AS product_key,
        pn.prd_id,
        pn.prd_key,
        pn.prd_nm,
        pn.cat_id,
        pc.cat,
        pc.subcat,
        pc.maintenance,
        pn.prd_cost,
        pn.prd_line,
        pn.prd_start_dt
    FROM silver.crm_prd_info pn
    LEFT JOIN silver.erp_px_cat_g1v2 pc ON pn.cat_id = pc.id
    WHERE pn.prd_end_dt IS NULL;              -- current version of each product only
    CALL etl.log_table(v_batch_id, 'gold', 'gold.dim_products', v_start);

    -- -------------------------------------------------------------------------
    -- gold.fact_sales
    -- -------------------------------------------------------------------------
    v_start := clock_timestamp();
    INSERT INTO gold.fact_sales (
        order_number, product_key, customer_key, order_date, shipping_date,
        due_date, sales_amount, quantity, price
    )
    SELECT
        sd.sls_ord_num,
        pr.product_key,
        cu.customer_key,
        sd.sls_order_dt,
        sd.sls_ship_dt,
        sd.sls_due_dt,
        sd.sls_sales,
        sd.sls_quantity,
        sd.sls_price
    FROM silver.crm_sales_details sd
    LEFT JOIN gold.dim_products  pr ON sd.sls_prd_key = pr.product_number
    LEFT JOIN gold.dim_customers cu ON sd.sls_cust_id = cu.customer_id;
    CALL etl.log_table(v_batch_id, 'gold', 'gold.fact_sales', v_start);

    ANALYZE gold.dim_customers;
    ANALYZE gold.dim_products;
    ANALYZE gold.fact_sales;

    RAISE NOTICE '==========================================';
    RAISE NOTICE 'Gold Layer loaded in % seconds',
        ROUND(EXTRACT(EPOCH FROM (clock_timestamp() - v_batch_start))::NUMERIC, 3);
    RAISE NOTICE '==========================================';

EXCEPTION
    WHEN others THEN
        RAISE NOTICE '==========================================';
        RAISE NOTICE 'ERROR OCCURRED DURING LOADING GOLD LAYER';
        RAISE NOTICE 'Error Message: %', SQLERRM;
        RAISE NOTICE 'Error SQL State Code: %', SQLSTATE;
        RAISE NOTICE '==========================================';
        RAISE;  -- re-raise: never report success on a failed load
END
$$;
