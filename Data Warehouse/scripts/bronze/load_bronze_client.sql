/*
===============================================================================
psql Script: Load Bronze Layer from the client side (\copy)
===============================================================================
Script Purpose:
    Same result as CALL bronze.load_bronze(...), but uses psql's \copy, which
    reads the CSV files from YOUR machine. This works without superuser rights
    and against remote / Docker / cloud PostgreSQL servers.

Usage:
    Run from the REPOSITORY ROOT (the \copy paths below are relative to it):
        psql -U postgres -d DataWarehouse -f "Data Warehouse/scripts/bronze/load_bronze_client.sql"
    It is also called automatically by run_pipeline.sql.
===============================================================================
*/
\set ON_ERROR_STOP on

SELECT gen_random_uuid() AS batch_id \gset
\echo '================================================'
\echo 'Loading Bronze Layer (client-side \\copy), batch' :batch_id
\echo '================================================'

SELECT clock_timestamp() AS t0 \gset
TRUNCATE TABLE bronze.crm_cust_info;
\copy bronze.crm_cust_info FROM 'Data Warehouse/row_dataset/source_crm/cust_info.csv' WITH (FORMAT csv, HEADER true)
CALL etl.log_table(:'batch_id', 'bronze', 'bronze.crm_cust_info', :'t0');

SELECT clock_timestamp() AS t0 \gset
TRUNCATE TABLE bronze.crm_prd_info;
\copy bronze.crm_prd_info FROM 'Data Warehouse/row_dataset/source_crm/prd_info.csv' WITH (FORMAT csv, HEADER true)
CALL etl.log_table(:'batch_id', 'bronze', 'bronze.crm_prd_info', :'t0');

SELECT clock_timestamp() AS t0 \gset
TRUNCATE TABLE bronze.crm_sales_details;
\copy bronze.crm_sales_details FROM 'Data Warehouse/row_dataset/source_crm/sales_details.csv' WITH (FORMAT csv, HEADER true)
CALL etl.log_table(:'batch_id', 'bronze', 'bronze.crm_sales_details', :'t0');

SELECT clock_timestamp() AS t0 \gset
TRUNCATE TABLE bronze.erp_loc_a101;
\copy bronze.erp_loc_a101 FROM 'Data Warehouse/row_dataset/source_erp/LOC_A101.csv' WITH (FORMAT csv, HEADER true)
CALL etl.log_table(:'batch_id', 'bronze', 'bronze.erp_loc_a101', :'t0');

SELECT clock_timestamp() AS t0 \gset
TRUNCATE TABLE bronze.erp_cust_az12;
\copy bronze.erp_cust_az12 FROM 'Data Warehouse/row_dataset/source_erp/CUST_AZ12.csv' WITH (FORMAT csv, HEADER true)
CALL etl.log_table(:'batch_id', 'bronze', 'bronze.erp_cust_az12', :'t0');

SELECT clock_timestamp() AS t0 \gset
TRUNCATE TABLE bronze.erp_px_cat_g1v2;
\copy bronze.erp_px_cat_g1v2 FROM 'Data Warehouse/row_dataset/source_erp/PX_CAT_G1V2.csv' WITH (FORMAT csv, HEADER true)
CALL etl.log_table(:'batch_id', 'bronze', 'bronze.erp_px_cat_g1v2', :'t0');
