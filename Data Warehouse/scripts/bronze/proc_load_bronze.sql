/*
===============================================================================
Stored Procedure: Load Bronze Layer (Source -> Bronze)
===============================================================================
Script Purpose:
    Loads the raw CRM + ERP CSV files into the 'bronze' schema.
    - Truncates each bronze table, then bulk-loads it with server-side COPY.
    - Logs row counts and durations into etl.load_log.
    - Any failure is RE-RAISED, so the caller (and CI) sees the error instead
      of a silent "completed" message on empty tables.

Database:
    PostgreSQL 13+

Parameters:
    p_data_dir TEXT - absolute path (as seen by the DATABASE SERVER) of the
                      'row_dataset' folder, e.g.
                      'D:/projects/this-repo/Data Warehouse/row_dataset'

Notes:
    Server-side COPY needs a superuser or a member of pg_read_server_files,
    and the path must exist on the machine running PostgreSQL.
    If that is not your setup, use the client-side loader instead:
        psql -f "Data Warehouse/scripts/bronze/load_bronze_client.sql"
    (run_pipeline.sql at the repo root uses that one).

Usage Example:
    CALL bronze.load_bronze('D:/projects/this-repo/Data Warehouse/row_dataset');
===============================================================================
*/

CREATE OR REPLACE PROCEDURE bronze.load_bronze(p_data_dir TEXT)
LANGUAGE plpgsql
AS $$
DECLARE
    v_batch_id    UUID        := gen_random_uuid();
    v_batch_start TIMESTAMPTZ := clock_timestamp();
    v_start       TIMESTAMPTZ;
    v_dir         TEXT        := rtrim(replace(p_data_dir, '\', '/'), '/');
    src           RECORD;
BEGIN
    IF p_data_dir IS NULL OR p_data_dir = '' THEN
        RAISE EXCEPTION 'p_data_dir is required: pass the absolute path of the row_dataset folder';
    END IF;

    RAISE NOTICE '================================================';
    RAISE NOTICE 'Loading Bronze Layer (batch %)', v_batch_id;
    RAISE NOTICE '================================================';

    FOR src IN
        SELECT * FROM (VALUES
            (1, 'bronze.crm_cust_info',     'source_crm/cust_info.csv'),
            (2, 'bronze.crm_prd_info',      'source_crm/prd_info.csv'),
            (3, 'bronze.crm_sales_details', 'source_crm/sales_details.csv'),
            (4, 'bronze.erp_loc_a101',      'source_erp/LOC_A101.csv'),
            (5, 'bronze.erp_cust_az12',     'source_erp/CUST_AZ12.csv'),
            (6, 'bronze.erp_px_cat_g1v2',   'source_erp/PX_CAT_G1V2.csv')
        ) AS t(load_order, table_name, file_name)
        ORDER BY load_order
    LOOP
        v_start := clock_timestamp();
        EXECUTE format('TRUNCATE TABLE %s', src.table_name);
        EXECUTE format('COPY %s FROM %L WITH (FORMAT csv, HEADER true)',
                       src.table_name, v_dir || '/' || src.file_name);
        CALL etl.log_table(v_batch_id, 'bronze', src.table_name::REGCLASS, v_start);
    END LOOP;

    RAISE NOTICE '==========================================';
    RAISE NOTICE 'Bronze Layer loaded in % seconds',
        ROUND(EXTRACT(EPOCH FROM (clock_timestamp() - v_batch_start))::NUMERIC, 3);
    RAISE NOTICE '==========================================';

EXCEPTION
    WHEN others THEN
        RAISE NOTICE '==========================================';
        RAISE NOTICE 'ERROR OCCURRED DURING LOADING BRONZE LAYER';
        RAISE NOTICE 'Error Message: %', SQLERRM;
        RAISE NOTICE 'Error SQL State Code: %', SQLSTATE;
        RAISE NOTICE '==========================================';
        RAISE;  -- re-raise: never report success on a failed load
END
$$;
