/*
===============================================================================
DDL Script: Create Gold Tables (Star Schema)
===============================================================================
Script Purpose:
    Creates the Gold layer: the final dimension and fact tables of the star
    schema. They are physical tables (not views) so that:
      - surrogate keys are assigned once per load, not recomputed by every
        query that touches them;
      - primary keys, a unique business key and foreign keys are enforced;
      - the fact table is indexed for the analytics queries.

    Load them with:  CALL gold.load_gold();   (see proc_load_gold.sql)

Note:
    Re-running this script drops and recreates the three tables. Any report
    view built on them (EDA scripts 12-17) is dropped too and must be
    re-created; run_pipeline.sql does both in the right order.
===============================================================================
*/

-- Drop whatever exists under these names (older versions created them as views)
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT c.relname, c.relkind
        FROM pg_class c
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'gold'
          AND c.relname IN ('fact_sales', 'dim_customers', 'dim_products')
    LOOP
        EXECUTE format('DROP %s IF EXISTS gold.%I CASCADE',
                       CASE r.relkind WHEN 'v' THEN 'VIEW'
                                      WHEN 'm' THEN 'MATERIALIZED VIEW'
                                      ELSE 'TABLE' END,
                       r.relname);
    END LOOP;
END
$$;

-- =============================================================================
-- Dimension: gold.dim_customers
-- =============================================================================
CREATE TABLE gold.dim_customers (
    customer_key     INT         PRIMARY KEY,      -- surrogate key
    customer_id      INT         NOT NULL UNIQUE,  -- business key (CRM id)
    customer_number  VARCHAR(50),
    first_name       VARCHAR(50),
    last_name        VARCHAR(50),
    country          VARCHAR(50),
    marital_status   VARCHAR(50),
    gender           VARCHAR(50),
    birthdate        DATE,
    create_date      DATE
);

-- =============================================================================
-- Dimension: gold.dim_products (current product versions only)
-- =============================================================================
CREATE TABLE gold.dim_products (
    product_key      INT         PRIMARY KEY,      -- surrogate key
    product_id       INT,
    product_number   VARCHAR(50) NOT NULL UNIQUE,  -- business key
    product_name     VARCHAR(50),
    category_id      VARCHAR(50),
    category         VARCHAR(50),
    subcategory      VARCHAR(50),
    maintenance      VARCHAR(50),
    cost             INT,
    product_line     VARCHAR(50),
    start_date       DATE
);

-- =============================================================================
-- Fact: gold.fact_sales
-- =============================================================================
CREATE TABLE gold.fact_sales (
    order_number     VARCHAR(50) NOT NULL,
    product_key      INT REFERENCES gold.dim_products (product_key),
    customer_key     INT REFERENCES gold.dim_customers (customer_key),
    order_date       DATE,
    shipping_date    DATE,
    due_date         DATE,
    sales_amount     INT,
    quantity         INT,
    price            INT
);

CREATE INDEX ix_fact_sales_customer ON gold.fact_sales (customer_key);
CREATE INDEX ix_fact_sales_product  ON gold.fact_sales (product_key);
CREATE INDEX ix_fact_sales_order    ON gold.fact_sales (order_number);
CREATE INDEX ix_fact_sales_date     ON gold.fact_sales (order_date);
