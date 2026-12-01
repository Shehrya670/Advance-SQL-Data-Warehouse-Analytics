/*
===============================================================================
ONE-COMMAND PIPELINE RUNNER
===============================================================================
Builds the whole project end-to-end:
    schemas -> bronze (raw CSV) -> silver (clean) -> gold (star schema)
    -> automated data-quality gate -> analytics report views
    -> dashboard data (dashboard/data.js)

Usage (run from the REPOSITORY ROOT; paths below are relative to it):

    createdb -U postgres DataWarehouse
    psql -U postgres -d DataWarehouse -f run_pipeline.sql

The run stops at the first error (ON_ERROR_STOP), and it also stops if any
'error'-severity data-quality check fails, so broken data never reaches the
reports.

Requires PostgreSQL 13+ (uses gen_random_uuid) and the psql client, which
ships with PostgreSQL / pgAdmin. Tested on PostgreSQL 17 and 18.
===============================================================================
*/
\set ON_ERROR_STOP on
\encoding UTF8
\pset pager off
\timing off

\echo ''
\echo '########  1/7  Schemas + ETL audit log  ########'
\i 'Data Warehouse/scripts/init_database.sql'

\echo ''
\echo '########  2/7  DDL + stored procedures  ########'
\i 'Data Warehouse/scripts/bronze/ddl_bronze.sql'
\i 'Data Warehouse/scripts/bronze/proc_load_bronze.sql'
\i 'Data Warehouse/scripts/silver/ddl_silver.sql'
\i 'Data Warehouse/scripts/silver/proc_load_silver.sql'
\i 'Data Warehouse/scripts/gold/ddl_gold.sql'
\i 'Data Warehouse/scripts/gold/proc_load_gold.sql'

\echo ''
\echo '########  3/7  Load bronze (raw CSV -> bronze)  ########'
\i 'Data Warehouse/scripts/bronze/load_bronze_client.sql'

\echo ''
\echo '########  4/7  Transform (bronze -> silver -> gold)  ########'
CALL silver.load_silver();
CALL gold.load_gold();

\echo ''
\echo '########  5/7  Data quality gate  ########'
\i 'Data Warehouse/tests/dq_framework.sql'
SELECT * FROM dq.run_checks();
CALL dq.assert_passed();

\echo ''
\echo '########  6/7  Analytics report views  ########'
-- Each script creates a gold.report_* view and then runs example analyses.
-- The example results are written to analytics_output.txt (repo root) so the
-- console stays readable; open that file to see every insight in one place.
\o analytics_output.txt
\i 'EDA + Advanced Data Analysis/scripts/12_report_customers.sql'
\i 'EDA + Advanced Data Analysis/scripts/12_report_products.sql'
\i 'EDA + Advanced Data Analysis/scripts/13_rfm_segmentation.sql'
\i 'EDA + Advanced Data Analysis/scripts/14_cohort_retention.sql'
\i 'EDA + Advanced Data Analysis/scripts/15_market_basket_analysis.sql'
\i 'EDA + Advanced Data Analysis/scripts/16_pareto_abc_analysis.sql'
\i 'EDA + Advanced Data Analysis/scripts/17_churn_risk_analysis.sql'
\o

\echo ''
\echo '########  7/7  Dashboard data  ########'
\i 'dashboard/export_dashboard_data.sql'

\echo ''
\echo '########  Load summary  ########'
SELECT layer, table_name, rows_loaded, duration_seconds
FROM etl.v_last_load
ORDER BY layer, table_name;

\echo ''
\echo 'Pipeline finished successfully.'
\echo 'Try:  SELECT * FROM gold.report_customer_rfm LIMIT 10;'
