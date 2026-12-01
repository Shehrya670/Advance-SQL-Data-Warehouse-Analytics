/*
===============================================================================
Stored Procedure: Load Silver Layer (Bronze -> Silver)
===============================================================================
Script Purpose:
    Performs the ETL (Extract, Transform, Load) process that populates the
    'silver' schema from the 'bronze' schema.
    Actions Performed:
        - Truncates Silver tables.
        - Inserts transformed and cleansed data from Bronze into Silver tables.
        - Logs row counts / durations into etl.load_log.
        - Re-raises any error so a failed load can never look successful.

Parameters:
    None.

Usage Example:
    CALL silver.load_silver();
===============================================================================
*/

-- -----------------------------------------------------------------------------
-- Helper: convert an integer date (YYYYMMDD) to DATE.
-- Returns NULL for 0, wrong length, out-of-range or impossible dates
-- (e.g. 20101332) instead of crashing the whole load.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION silver.fn_int_to_date(p_value INT)
RETURNS DATE
LANGUAGE plpgsql
IMMUTABLE
AS $$
BEGIN
    IF p_value IS NULL OR p_value < 19000101 OR p_value > 20991231 THEN
        RETURN NULL;
    END IF;
    RETURN to_date(p_value::TEXT, 'YYYYMMDD');
EXCEPTION
    WHEN others THEN
        RETURN NULL;
END
$$;


CREATE OR REPLACE PROCEDURE silver.load_silver()
LANGUAGE plpgsql
AS $$
DECLARE
    v_batch_id    UUID        := gen_random_uuid();
    v_batch_start TIMESTAMPTZ := clock_timestamp();
    v_start       TIMESTAMPTZ;
BEGIN
    RAISE NOTICE '================================================';
    RAISE NOTICE 'Loading Silver Layer (batch %)', v_batch_id;
    RAISE NOTICE '================================================';

    -- -------------------------------------------------------------------------
    -- silver.crm_cust_info
    -- -------------------------------------------------------------------------
    v_start := clock_timestamp();
    TRUNCATE TABLE silver.crm_cust_info;
    INSERT INTO silver.crm_cust_info (
        cst_id, cst_key, cst_firstname, cst_lastname,
        cst_marital_status, cst_gndr, cst_create_date
    )
    SELECT
        cst_id,
        TRIM(cst_key)       AS cst_key,
        TRIM(cst_firstname) AS cst_firstname,
        TRIM(cst_lastname)  AS cst_lastname,
        CASE UPPER(TRIM(cst_marital_status))
            WHEN 'S' THEN 'Single'
            WHEN 'M' THEN 'Married'
            ELSE 'n/a'
        END AS cst_marital_status,          -- Normalize marital status
        CASE UPPER(TRIM(cst_gndr))
            WHEN 'F' THEN 'Female'
            WHEN 'M' THEN 'Male'
            ELSE 'n/a'
        END AS cst_gndr,                    -- Normalize gender
        cst_create_date
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC) AS flag_last
        FROM bronze.crm_cust_info
        WHERE cst_id IS NOT NULL
    ) AS ranked          -- alias required on PostgreSQL < 16
    WHERE flag_last = 1; -- Keep the most recent record per customer
    CALL etl.log_table(v_batch_id, 'silver', 'silver.crm_cust_info', v_start);

    -- -------------------------------------------------------------------------
    -- silver.crm_prd_info
    -- -------------------------------------------------------------------------
    v_start := clock_timestamp();
    TRUNCATE TABLE silver.crm_prd_info;
    INSERT INTO silver.crm_prd_info (
        prd_id, cat_id, prd_key, prd_nm, prd_cost, prd_line, prd_start_dt, prd_end_dt
    )
    SELECT
        prd_id,
        REPLACE(SUBSTRING(TRIM(prd_key), 1, 5), '-', '_') AS cat_id,   -- Category ID
        SUBSTRING(TRIM(prd_key), 7)                       AS prd_key,  -- Product key
        TRIM(prd_nm)                                      AS prd_nm,
        COALESCE(prd_cost, 0)                             AS prd_cost,
        CASE UPPER(TRIM(prd_line))
            WHEN 'M' THEN 'Mountain'
            WHEN 'R' THEN 'Road'
            WHEN 'S' THEN 'Other Sales'
            WHEN 'T' THEN 'Touring'
            ELSE 'n/a'
        END                                               AS prd_line,
        CAST(prd_start_dt AS DATE)                        AS prd_start_dt,
        -- SCD-2 style validity: end = one day before the next version starts
        CAST(LEAD(prd_start_dt) OVER (PARTITION BY prd_key ORDER BY prd_start_dt)
             - INTERVAL '1 day' AS DATE)                  AS prd_end_dt
    FROM bronze.crm_prd_info;
    CALL etl.log_table(v_batch_id, 'silver', 'silver.crm_prd_info', v_start);

    -- -------------------------------------------------------------------------
    -- silver.crm_sales_details
    -- -------------------------------------------------------------------------
    v_start := clock_timestamp();
    TRUNCATE TABLE silver.crm_sales_details;
    INSERT INTO silver.crm_sales_details (
        sls_ord_num, sls_prd_key, sls_cust_id,
        sls_order_dt, sls_ship_dt, sls_due_dt,
        sls_sales, sls_quantity, sls_price
    )
    SELECT
        sls_ord_num,
        sls_prd_key,
        sls_cust_id,
        sls_order_dt,
        sls_ship_dt,
        sls_due_dt,
        sales_fixed,
        sls_quantity,
        -- Derive price from the CORRECTED sales value when it is missing/invalid.
        -- NULLIF prevents a division-by-zero crash on quantity = 0.
        CASE
            WHEN sls_price IS NULL OR sls_price <= 0
                THEN COALESCE(ABS(NULLIF(sls_price, 0)),
                              sales_fixed / NULLIF(sls_quantity, 0))
            ELSE sls_price
        END AS sls_price
    FROM (
        SELECT
            TRIM(sls_ord_num)                          AS sls_ord_num,
            TRIM(sls_prd_key)                          AS sls_prd_key,
            sls_cust_id,
            silver.fn_int_to_date(sls_order_dt)        AS sls_order_dt,
            silver.fn_int_to_date(sls_ship_dt)         AS sls_ship_dt,
            silver.fn_int_to_date(sls_due_dt)          AS sls_due_dt,
            sls_quantity,
            sls_price,
            -- Recalculate sales when missing, non-positive or inconsistent
            -- (only possible when a usable price exists).
            CASE
                WHEN NULLIF(sls_price, 0) IS NOT NULL
                 AND (sls_sales IS NULL OR sls_sales <= 0
                      OR sls_sales <> sls_quantity * ABS(sls_price))
                    THEN sls_quantity * ABS(sls_price)
                ELSE sls_sales
            END                                        AS sales_fixed
        FROM bronze.crm_sales_details
    ) AS s;
    CALL etl.log_table(v_batch_id, 'silver', 'silver.crm_sales_details', v_start);

    -- -------------------------------------------------------------------------
    -- silver.erp_cust_az12
    -- -------------------------------------------------------------------------
    v_start := clock_timestamp();
    TRUNCATE TABLE silver.erp_cust_az12;
    INSERT INTO silver.erp_cust_az12 (cid, bdate, gen)
    SELECT
        CASE
            WHEN TRIM(cid) LIKE 'NAS%' THEN SUBSTRING(TRIM(cid), 4) -- Remove 'NAS' prefix
            ELSE TRIM(cid)
        END AS cid,
        CASE
            WHEN bdate > CURRENT_DATE OR bdate < DATE '1924-01-01' THEN NULL
            ELSE bdate
        END AS bdate, -- Future / implausible (100+ years) birthdates -> NULL
        CASE
            WHEN UPPER(TRIM(gen)) IN ('F', 'FEMALE') THEN 'Female'
            WHEN UPPER(TRIM(gen)) IN ('M', 'MALE')   THEN 'Male'
            ELSE 'n/a'
        END AS gen
    FROM bronze.erp_cust_az12;
    CALL etl.log_table(v_batch_id, 'silver', 'silver.erp_cust_az12', v_start);

    -- -------------------------------------------------------------------------
    -- silver.erp_loc_a101
    -- -------------------------------------------------------------------------
    v_start := clock_timestamp();
    TRUNCATE TABLE silver.erp_loc_a101;
    INSERT INTO silver.erp_loc_a101 (cid, cntry)
    SELECT
        REPLACE(TRIM(cid), '-', '') AS cid,
        CASE
            WHEN TRIM(cntry) = 'DE'                  THEN 'Germany'
            WHEN TRIM(cntry) IN ('US', 'USA')        THEN 'United States'
            WHEN cntry IS NULL OR TRIM(cntry) = ''   THEN 'n/a'
            ELSE TRIM(cntry)
        END AS cntry
    FROM bronze.erp_loc_a101;
    CALL etl.log_table(v_batch_id, 'silver', 'silver.erp_loc_a101', v_start);

    -- -------------------------------------------------------------------------
    -- silver.erp_px_cat_g1v2
    -- -------------------------------------------------------------------------
    v_start := clock_timestamp();
    TRUNCATE TABLE silver.erp_px_cat_g1v2;
    INSERT INTO silver.erp_px_cat_g1v2 (id, cat, subcat, maintenance)
    SELECT
        TRIM(id),
        TRIM(cat),
        TRIM(subcat),
        TRIM(maintenance)
    FROM bronze.erp_px_cat_g1v2;
    CALL etl.log_table(v_batch_id, 'silver', 'silver.erp_px_cat_g1v2', v_start);

    RAISE NOTICE '==========================================';
    RAISE NOTICE 'Silver Layer loaded in % seconds',
        ROUND(EXTRACT(EPOCH FROM (clock_timestamp() - v_batch_start))::NUMERIC, 3);
    RAISE NOTICE '==========================================';

EXCEPTION
    WHEN others THEN
        RAISE NOTICE '==========================================';
        RAISE NOTICE 'ERROR OCCURRED DURING LOADING SILVER LAYER';
        RAISE NOTICE 'Error Message: %', SQLERRM;
        RAISE NOTICE 'Error SQL State Code: %', SQLSTATE;
        RAISE NOTICE '==========================================';
        RAISE;  -- re-raise: never report success on a failed load
END
$$;
