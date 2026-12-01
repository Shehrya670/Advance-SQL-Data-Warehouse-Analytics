/*
=============================================================
OPTIONAL: Standalone Analytics Database (from exported CSVs)
=============================================================
Script Purpose:
    Lets you run the EDA / analytics scripts WITHOUT building the warehouse:
    it creates a 'gold' schema with physical tables and loads the exported
    gold CSV files from ../dataset.

    >>> Do NOT run this inside the "DataWarehouse" database. <<<
    There, 'gold' already exists as views built by the ETL pipeline, and this
    script would drop them. Use a separate database instead:

        CREATE DATABASE "DataWarehouseAnalytics";
        \c DataWarehouseAnalytics

    Run with psql from the REPOSITORY ROOT (the \copy paths are relative):
        psql -U postgres -d DataWarehouseAnalytics -f "EDA + Advanced Data Analysis/scripts/00_init_database.sql"

WARNING:
    Drops and recreates schema 'gold' in the current database.
*/
\set ON_ERROR_STOP on

DROP SCHEMA IF EXISTS gold CASCADE; -- CASCADE also removes report views from earlier runs
CREATE SCHEMA gold;

CREATE TABLE gold.dim_customers(
	customer_key    INT PRIMARY KEY,
	customer_id     INT,
	customer_number VARCHAR(50),
	first_name      VARCHAR(50),
	last_name       VARCHAR(50),
	country         VARCHAR(50),
	marital_status  VARCHAR(50),
	gender          VARCHAR(50),
	birthdate       DATE,
	create_date     DATE
);

CREATE TABLE gold.dim_products(
	product_key    INT PRIMARY KEY,
	product_id     INT,
	product_number VARCHAR(50),
	product_name   VARCHAR(50),
	category_id    VARCHAR(50),
	category       VARCHAR(50),
	subcategory    VARCHAR(50),
	maintenance    VARCHAR(50),
	cost           INT,
	product_line   VARCHAR(50),
	start_date     DATE
);

CREATE TABLE gold.fact_sales(
	order_number  VARCHAR(50),
	product_key   INT REFERENCES gold.dim_products (product_key),
	customer_key  INT REFERENCES gold.dim_customers (customer_key),
	order_date    DATE,
	shipping_date DATE,
	due_date      DATE,
	sales_amount  INT,
	quantity      SMALLINT,
	price         INT
);

\copy gold.dim_customers FROM 'EDA + Advanced Data Analysis/dataset/gold.dim_customers.csv' WITH (FORMAT csv, HEADER true)
\copy gold.dim_products  FROM 'EDA + Advanced Data Analysis/dataset/gold.dim_products.csv'  WITH (FORMAT csv, HEADER true)
\copy gold.fact_sales    FROM 'EDA + Advanced Data Analysis/dataset/gold.fact_sales.csv'    WITH (FORMAT csv, HEADER true)

CREATE INDEX ix_fact_sales_customer ON gold.fact_sales (customer_key);
CREATE INDEX ix_fact_sales_product  ON gold.fact_sales (product_key);
CREATE INDEX ix_fact_sales_order    ON gold.fact_sales (order_number);
ANALYZE gold.dim_customers, gold.dim_products, gold.fact_sales;
