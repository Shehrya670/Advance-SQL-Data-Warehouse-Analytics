/*
=============================================================
Create Schemas (+ ETL audit objects)
=============================================================
Script Purpose:
    Creates the schemas used by the warehouse inside the CURRENT database:
        bronze  -> raw data, loaded as-is from the CSV sources
        silver  -> cleaned & standardized data
        gold    -> business-ready star schema (tables) + report views
        etl     -> pipeline audit log (row counts / durations per load)

    Create the database first (once), then connect to it and run this script:
        CREATE DATABASE "DataWarehouse";
        \c DataWarehouse

WARNING:
    Running this script DROPS the bronze, silver and gold schemas (CASCADE)
    and every object inside them. All warehouse data is rebuilt from scratch.

    The etl schema is NOT dropped: etl.load_log keeps the history of every
    run, so load volumes and durations can be compared over time.
*/

-- CASCADE is required: a plain DROP SCHEMA fails as soon as the schema
-- contains tables/views (i.e. on every re-run of the pipeline).
DROP SCHEMA IF EXISTS gold   CASCADE;
DROP SCHEMA IF EXISTS silver CASCADE;
DROP SCHEMA IF EXISTS bronze CASCADE;

CREATE SCHEMA bronze;
CREATE SCHEMA silver;
CREATE SCHEMA gold;
CREATE SCHEMA IF NOT EXISTS etl;

-- =============================================================================
-- ETL audit log: one row per table load, kept across runs
-- =============================================================================
CREATE TABLE IF NOT EXISTS etl.load_log (
    log_id           BIGSERIAL   PRIMARY KEY,
    batch_id         UUID        NOT NULL,
    layer            TEXT        NOT NULL,
    table_name       TEXT        NOT NULL,
    rows_loaded      BIGINT      NOT NULL,
    started_at       TIMESTAMPTZ NOT NULL,
    finished_at      TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    duration_seconds NUMERIC(10,3)
        GENERATED ALWAYS AS (EXTRACT(EPOCH FROM (finished_at - started_at))) STORED
);

-- Records the row count of a freshly loaded table into etl.load_log
CREATE OR REPLACE PROCEDURE etl.log_table(
    p_batch_id   UUID,
    p_layer      TEXT,
    p_table      REGCLASS,
    p_started_at TIMESTAMPTZ
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows BIGINT;
BEGIN
    EXECUTE format('SELECT COUNT(*) FROM %s', p_table) INTO v_rows;

    INSERT INTO etl.load_log (batch_id, layer, table_name, rows_loaded, started_at)
    VALUES (p_batch_id, p_layer, p_table::TEXT, v_rows, p_started_at);

    RAISE NOTICE '>> % : % rows in % s',
        p_table, v_rows,
        ROUND(EXTRACT(EPOCH FROM (clock_timestamp() - p_started_at))::NUMERIC, 3);
END
$$;

-- Latest run per table, handy for monitoring
CREATE OR REPLACE VIEW etl.v_last_load AS
SELECT DISTINCT ON (table_name)
    layer, table_name, rows_loaded, duration_seconds, finished_at, batch_id
FROM etl.load_log
ORDER BY table_name, finished_at DESC;

-- One row per table per day: spot volume changes or slow loads over time
CREATE OR REPLACE VIEW etl.v_load_history AS
SELECT
    finished_at::DATE                  AS load_date,
    layer,
    table_name,
    COUNT(*)                           AS loads,
    MAX(rows_loaded)                   AS max_rows,
    MIN(rows_loaded)                   AS min_rows,
    ROUND(AVG(duration_seconds), 3)    AS avg_duration_seconds
FROM etl.load_log
GROUP BY finished_at::DATE, layer, table_name;
