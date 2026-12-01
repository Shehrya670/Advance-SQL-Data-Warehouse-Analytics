/*
===============================================================================
Automated Data Quality Framework
===============================================================================
Script Purpose:
    Turns the manual "run this query and eyeball the result" checks from
    quality_checks_silver.sql / quality_checks_gold.sql into an automated,
    repeatable test suite:

      dq.checks          -> registry of checks (each one = a query returning
                            the FAILING rows; 0 rows = pass)
      dq.check_results   -> history of every execution, kept across runs
      dq.v_run_history   -> one row per run: passed / warnings / failures
      dq.run_checks()    -> executes all (or one layer of) checks, stores and
                            returns the results
      dq.assert_passed() -> raises an exception if any 'error' severity check
                            failed in the latest run, so the pipeline STOPS
                            instead of publishing bad data to gold.

    severity:
      error -> blocks the pipeline
      warn  -> reported, does not block (known source-data gaps)

Usage:
    SELECT * FROM dq.run_checks();          -- all layers
    SELECT * FROM dq.run_checks('gold');    -- one layer
    CALL dq.assert_passed();
    SELECT * FROM dq.v_latest_results;
    SELECT * FROM dq.v_run_history;
===============================================================================
*/

-- The schema and the results history are kept across runs; only the check
-- registry is rebuilt, so edits to the checks below take effect each run.
CREATE SCHEMA IF NOT EXISTS dq;

DROP TABLE IF EXISTS dq.checks;
CREATE TABLE dq.checks (
    check_id     SERIAL PRIMARY KEY,
    layer        TEXT NOT NULL CHECK (layer IN ('silver', 'gold')),
    check_name   TEXT NOT NULL UNIQUE,
    severity     TEXT NOT NULL CHECK (severity IN ('error', 'warn')),
    description  TEXT NOT NULL,
    failing_rows_sql TEXT NOT NULL      -- query returning the offending rows
);

CREATE TABLE IF NOT EXISTS dq.check_results (
    result_id    BIGSERIAL PRIMARY KEY,
    run_id       UUID        NOT NULL,
    run_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    check_name   TEXT        NOT NULL,
    layer        TEXT        NOT NULL,
    severity     TEXT        NOT NULL,
    failed_rows  BIGINT      NOT NULL,
    status       TEXT        NOT NULL   -- PASS / FAIL / WARN
);

-- =============================================================================
-- Check registry
-- =============================================================================
INSERT INTO dq.checks (layer, check_name, severity, description, failing_rows_sql) VALUES
-- ---------------------------- silver ---------------------------------------
('silver', 'crm_cust_info_pk_unique_not_null', 'error',
 'Customer id must be unique and not null',
 $q$SELECT cst_id FROM silver.crm_cust_info GROUP BY cst_id HAVING COUNT(*) > 1 OR cst_id IS NULL$q$),

('silver', 'crm_cust_info_names_trimmed', 'error',
 'No leading/trailing spaces in customer names',
 $q$SELECT 1 FROM silver.crm_cust_info WHERE cst_firstname <> TRIM(cst_firstname) OR cst_lastname <> TRIM(cst_lastname)$q$),

('silver', 'crm_cust_info_domains', 'error',
 'Marital status / gender use the standardized vocabulary',
 $q$SELECT 1 FROM silver.crm_cust_info WHERE cst_marital_status NOT IN ('Single','Married','n/a') OR cst_gndr NOT IN ('Male','Female','n/a')$q$),

('silver', 'crm_prd_info_pk_unique_not_null', 'error',
 'Product id must be unique and not null',
 $q$SELECT prd_id FROM silver.crm_prd_info GROUP BY prd_id HAVING COUNT(*) > 1 OR prd_id IS NULL$q$),

('silver', 'crm_prd_info_cost_valid', 'error',
 'Product cost is not null and not negative',
 $q$SELECT 1 FROM silver.crm_prd_info WHERE prd_cost < 0 OR prd_cost IS NULL$q$),

('silver', 'crm_prd_info_line_domain', 'error',
 'Product line uses the standardized vocabulary',
 $q$SELECT 1 FROM silver.crm_prd_info WHERE prd_line NOT IN ('Mountain','Road','Other Sales','Touring','n/a')$q$),

('silver', 'crm_prd_info_date_order', 'error',
 'Product end date is not before start date',
 $q$SELECT 1 FROM silver.crm_prd_info WHERE prd_end_dt < prd_start_dt$q$),

('silver', 'crm_sales_date_order', 'error',
 'Order date is not after ship / due date',
 $q$SELECT 1 FROM silver.crm_sales_details WHERE sls_order_dt > sls_ship_dt OR sls_order_dt > sls_due_dt$q$),

('silver', 'crm_sales_amount_consistent', 'error',
 'sales = quantity * price, all positive and not null',
 $q$SELECT 1 FROM silver.crm_sales_details
    WHERE sls_sales <> sls_quantity * sls_price
       OR sls_sales IS NULL OR sls_quantity IS NULL OR sls_price IS NULL
       OR sls_sales <= 0 OR sls_quantity <= 0 OR sls_price <= 0$q$),

('silver', 'crm_sales_order_date_present', 'warn',
 'Sales lines with an unparseable order date (excluded from time analysis)',
 $q$SELECT 1 FROM silver.crm_sales_details WHERE sls_order_dt IS NULL$q$),

('silver', 'crm_sales_row_reconciliation', 'error',
 'Silver keeps every bronze sales line (no rows silently dropped)',
 $q$SELECT 1 WHERE (SELECT COUNT(*) FROM bronze.crm_sales_details) <> (SELECT COUNT(*) FROM silver.crm_sales_details)$q$),

('silver', 'erp_cust_az12_bdate_range', 'error',
 'Birthdates between 1924-01-01 and today',
 $q$SELECT 1 FROM silver.erp_cust_az12 WHERE bdate < DATE '1924-01-01' OR bdate > CURRENT_DATE$q$),

('silver', 'erp_cust_az12_gender_domain', 'error',
 'Gender uses the standardized vocabulary',
 $q$SELECT 1 FROM silver.erp_cust_az12 WHERE gen NOT IN ('Male','Female','n/a')$q$),

('silver', 'erp_loc_a101_country_not_blank', 'error',
 'Country is never blank / null (n/a instead)',
 $q$SELECT 1 FROM silver.erp_loc_a101 WHERE cntry IS NULL OR TRIM(cntry) = ''$q$),

('silver', 'erp_px_cat_trimmed', 'error',
 'No leading/trailing spaces in category attributes',
 $q$SELECT 1 FROM silver.erp_px_cat_g1v2 WHERE cat <> TRIM(cat) OR subcat <> TRIM(subcat) OR maintenance <> TRIM(maintenance)$q$),

-- ----------------------------- gold ----------------------------------------
('gold', 'dim_customers_key_unique', 'error',
 'Surrogate customer_key is unique',
 $q$SELECT customer_key FROM gold.dim_customers GROUP BY customer_key HAVING COUNT(*) > 1$q$),

('gold', 'dim_customers_business_key_unique', 'error',
 'One row per customer_id (joins did not fan out)',
 $q$SELECT customer_id FROM gold.dim_customers GROUP BY customer_id HAVING COUNT(*) > 1$q$),

('gold', 'dim_products_key_unique', 'error',
 'Surrogate product_key is unique',
 $q$SELECT product_key FROM gold.dim_products GROUP BY product_key HAVING COUNT(*) > 1$q$),

('gold', 'fact_sales_orphan_customers', 'error',
 'Every fact row links to a customer',
 $q$SELECT 1 FROM gold.fact_sales f LEFT JOIN gold.dim_customers c ON c.customer_key = f.customer_key WHERE c.customer_key IS NULL$q$),

('gold', 'fact_sales_orphan_products', 'error',
 'Every fact row links to a product',
 $q$SELECT 1 FROM gold.fact_sales f LEFT JOIN gold.dim_products p ON p.product_key = f.product_key WHERE p.product_key IS NULL$q$),

('gold', 'fact_sales_row_reconciliation', 'error',
 'Fact table has exactly one row per silver sales line',
 $q$SELECT 1 WHERE (SELECT COUNT(*) FROM gold.fact_sales) <> (SELECT COUNT(*) FROM silver.crm_sales_details)$q$),

('gold', 'fact_sales_revenue_reconciliation', 'error',
 'Total revenue in gold equals total revenue in silver',
 $q$SELECT 1 WHERE (SELECT SUM(sales_amount) FROM gold.fact_sales) IS DISTINCT FROM (SELECT SUM(sls_sales) FROM silver.crm_sales_details)$q$),

('gold', 'dim_products_category_present', 'warn',
 'Products without an ERP category mapping',
 $q$SELECT 1 FROM gold.dim_products WHERE category IS NULL$q$),

('gold', 'dim_customers_country_known', 'warn',
 'Customers without a known country',
 $q$SELECT 1 FROM gold.dim_customers WHERE country = 'n/a'$q$);


-- =============================================================================
-- Runner
-- =============================================================================
CREATE OR REPLACE FUNCTION dq.run_checks(p_layer TEXT DEFAULT NULL)
RETURNS TABLE (layer TEXT, check_name TEXT, severity TEXT, failed_rows BIGINT, status TEXT)
LANGUAGE plpgsql
AS $$
DECLARE
    v_run_id UUID := gen_random_uuid();
    v_failed BIGINT;
    c        RECORD;
BEGIN
    FOR c IN
        SELECT * FROM dq.checks k
        WHERE p_layer IS NULL OR k.layer = p_layer
        ORDER BY k.check_id
    LOOP
        EXECUTE format('SELECT COUNT(*) FROM (%s) AS failing', c.failing_rows_sql) INTO v_failed;

        INSERT INTO dq.check_results (run_id, check_name, layer, severity, failed_rows, status)
        VALUES (v_run_id, c.check_name, c.layer, c.severity, v_failed,
                CASE WHEN v_failed = 0 THEN 'PASS'
                     WHEN c.severity = 'error' THEN 'FAIL'
                     ELSE 'WARN' END);
    END LOOP;

    RETURN QUERY
        SELECT r.layer, r.check_name, r.severity, r.failed_rows, r.status
        FROM dq.check_results r
        WHERE r.run_id = v_run_id
        ORDER BY r.result_id;
END
$$;

CREATE OR REPLACE VIEW dq.v_latest_results AS
SELECT r.*
FROM dq.check_results r
WHERE r.run_id = (SELECT run_id FROM dq.check_results ORDER BY result_id DESC LIMIT 1);

CREATE OR REPLACE VIEW dq.v_run_history AS
SELECT
    run_id,
    MIN(run_at)                                  AS run_at,
    COUNT(*)                                     AS checks,
    COUNT(*) FILTER (WHERE status = 'PASS')      AS passed,
    COUNT(*) FILTER (WHERE status = 'WARN')      AS warnings,
    COUNT(*) FILTER (WHERE status = 'FAIL')      AS failures
FROM dq.check_results
GROUP BY run_id;

CREATE OR REPLACE PROCEDURE dq.assert_passed()
LANGUAGE plpgsql
AS $$
DECLARE
    v_failed TEXT;
BEGIN
    SELECT string_agg(check_name || ' (' || failed_rows || ' rows)', ', ')
    INTO v_failed
    FROM dq.v_latest_results
    WHERE status = 'FAIL';

    IF v_failed IS NOT NULL THEN
        RAISE EXCEPTION 'Data quality gate FAILED: %', v_failed;
    END IF;

    RAISE NOTICE 'Data quality gate passed (% checks, % warnings)',
        (SELECT COUNT(*) FROM dq.v_latest_results),
        (SELECT COUNT(*) FROM dq.v_latest_results WHERE status = 'WARN');
END
$$;
