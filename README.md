# 🚀 Advance SQL Project : Data Warehousing + EDA + Advanced Data Analytics

![Project Banner](banner.png)

A complete, end-to-end **SQL-driven Data Warehouse & Analytics Project**, covering:

- **Data Modeling & ETL Pipeline (Bronze → Silver → Gold)**
- **Data Cleaning, Standardization & Transformation**
- **EDA + Advanced SQL Analytics**
- **Customer & Product Reporting**
- **Business Insights & KPI Generation**

This project simulates a **real industry-grade data engineering + business analytics workflow**, starting from raw ERP & CRM datasets and delivering production-ready insights using SQL.

![Tool](https://img.shields.io/badge/Tool-PostgreSQL-blue) ![Tool](https://img.shields.io/badge/Tool-Advanced_SQL-blueviolet) ![Process](https://img.shields.io/badge/Process-Data_Warehousing_|_ETL-orange) ![Process](https://img.shields.io/badge/Process-Star_Schema_|_Data_Modeling-yellow) ![Feature](https://img.shields.io/badge/Feature-EDA_|_Advanced_Analytics-lightgreen) ![Feature](https://img.shields.io/badge/Feature-Fact_|_Dimension_Tables-green) ![Domain](https://img.shields.io/badge/Domain-Retail_Analytics-red) ![Type](https://img.shields.io/badge/Type-End_to_End_Project-critical) ![Status](https://img.shields.io/badge/Status-Completed-success) [![Live Dashboard](https://img.shields.io/badge/Live-Dashboard-0b5d63)](https://shehrya670.github.io/Advance-SQL-Data-Warehouse-Analytics/dashboard/)

### 📊 [View the live insights dashboard →](https://shehrya670.github.io/Advance-SQL-Data-Warehouse-Analytics/dashboard/)

[![Dashboard preview: KPI tiles, monthly revenue trend, and revenue by category and country](dashboard/preview.png)](https://shehrya670.github.io/Advance-SQL-Data-Warehouse-Analytics/dashboard/)

---

## 🔍 Summary  
This project builds a complete SQL Data Warehouse (Bronze → Silver → Gold) and performs advanced EDA + analytics to generate customer and product insights for a retail business.

---

## 🆕 What's New in v2

| Area | Upgrade |
|------|---------|
| ⚡ **One-command build** | `psql -f run_pipeline.sql` builds schemas → bronze → silver → gold → quality gate → analytics views → dashboard data in about 10 seconds |
| 🛡️ **Automated data-quality gate** | 24 registered checks (`dq` schema), results kept across runs; any *error*-severity failure **stops the pipeline** before bad data reaches the reports |
| 📒 **ETL audit log** | Every table load (bronze, silver, gold) records row count + duration in `etl.load_log`, kept across runs |
| 🧱 **Gold as real tables** | Star schema stored as tables with primary, unique and foreign keys plus indexes, loaded by `gold.load_gold()` |
| 🧮 **Advanced analytics pack** | RFM segmentation, cohort retention, market-basket analysis (support / confidence / lift), Pareto & ABC classification, churn risk based on each customer's own purchase rhythm |
| 📊 **Insights dashboard** | **[Live on GitHub Pages](https://shehrya670.github.io/Advance-SQL-Data-Warehouse-Analytics/dashboard/)** ([source](dashboard/index.html)): tabbed BI dashboard (Overview · Customers · Products · Data quality) with a year filter and dark mode, regenerated from the warehouse on every pipeline run |
| 🐞 **Bug fixes** | Silent ETL failures, broken customer report, wrong age groups, meaningless recency, corrupted CSV exports and more (see [Fixes](#-fixes-in-v2)) |

---

## 📚 Table of Contents

- [🆕 What's New in v2](#-whats-new-in-v2)
- [🧩 Business Problem](#-business-problem)
- [🚀 Project Overview](#-project-overview)
- [🏗️ Project Architecture & Diagrams](#️-project-architecture--diagrams)
- [🏗️ Tech Stack](#️-tech-stack)
- [🧠 Key Skills Demonstrated](#-key-skills-demonstrated)
- [🗂️ Project Folder Structure](#️-project-folder-structure)
- [🛠️ Key Features](#-key-features)
- [📊 Reports Generated](#-reports-generated)
- [🧬 Data Architecture Flow](#-data-architecture-flow)
- [📁 Important Files](#-important-files)
- [📈 Key Outcomes](#-key-outcomes)
- [🎓 What I Will Learn](#-what-i-will-learn)
- [📥 Clone This Repository](#-clone-this-repository)
- [🏁 How to Run This Project](#-how-to-run-this-project)
- [🔍 Advanced Analytics Pack](#-advanced-analytics-pack)
- [🛡️ Data Quality Framework](#️-data-quality-framework)
- [🐞 Fixes in v2](#-fixes-in-v2)
- [⭐ Project Highlights (for Resume / Portfolio)](#-project-highlights-for-resume--portfolio)
- [📑 License](#-license)
- [⚠️ Dataset Disclaimer](#-dataset-disclaimer)
- [🧑‍💻 Author](#-author)

---

# 🧩 Business Problem

> 🏪 **Retail Company Issue:**  
> Data scattered across ERP & CRM → no unified reporting → poor insights → inconsistent decisions.

You built a scalable **Data Warehouse + Analytics System** to solve:

- Scattered data  
- Inconsistent formats  
- No single source of truth  
- No customer or product performance tracking  
- No advanced reporting  

The result is a **clean, scalable, analytics-ready warehouse**.

---

# 🚀 Project Overview

This project demonstrates how to build and analyze a data warehouse environment using SQL.  
It includes:

### ✅ 1. Data Warehouse Development
- Data ingestion (Bronze layer)  
- Data cleaning & harmonization (Silver layer)  
- Business modeling & fact/dimension tables (Gold layer)  
- Stored procedures for ETL  
- Data quality testing  
- Documentation (data model, flow diagrams, architecture)

### ✅ 2. EDA + Advanced SQL Data Analysis
Using advanced SQL analytics techniques:
- Ranking  
- Segmentation  
- Cumulative metrics  
- Change-over-time analysis  
- Performance metrics  
- Customer & Product reports  
- KPI calculations  
- Exploratory Data Analysis insights  

### ✅ 3. Advanced Reporting
SQL-based dashboards & reports:
- **Customer Analytics Report**
- **Product Performance Report**

---

# 🏗️ Project Architecture & Diagrams

### 📌 Overall Architecture  
![Architecture](Data%20Warehouse/docs/data_architecture.png)

### 🕸 Mesh Architecture Layers  
![Mesh Architecture](Data%20Warehouse/docs/Mesh_Architecture_Layers.png)

### 🔗 Data Integration Workflow  
![Data Integration](Data%20Warehouse/docs/data_integration.png)

### 🔄 Data Flow Diagram  
![Data Flow](Data%20Warehouse/docs/data_flow.png)

### 🧩 Star Schema Data Model  
![Data Model](Data%20Warehouse/docs/data_model.png)

---

# 🏗️ Tech Stack

| Layer | Tools Used |
|------|------------|
| Data Warehouse | PostgreSQL / SQL |
| Data Modeling | Star Schema, Dimensional Modeling |
| ETL Pipeline | PL/pgSQL Stored Procedures, psql `\copy`, one-command runner |
| Data Quality | Registry-driven automated checks (`dq` schema) + ETL audit log (`etl` schema) |
| EDA & Analytics | SQL (Window functions, Aggregations, CTEs) |
| Visualization | HTML/SVG dashboard, data exported from SQL (`dashboard/data.js`) |
| Documentation | Markdown, PNG diagrams |

---

# 🧠 Key Skills Demonstrated

- Advanced SQL (Window Functions, CTEs, Ranking Functions)  
- Data Warehousing (Bronze–Silver–Gold architecture)  
- ETL Pipeline Development  
- Fact & Dimension Modeling  
- Data Cleaning & Standardization  
- Analytical Reporting & KPI Design  
- Data Architecture Documentation  

---

# 🗂️ Project Folder Structure

```
Advance-SQL-Project-Data-Warehousing-EDA-Advanced-Data-Analytics/
│
│── 📄 README.md                               ← Main Project Documentation
│── 📑 LICENSE                                  ← License for Project
│── ⚡ run_pipeline.sql                         ← ONE-COMMAND build of the whole project
│── 🚫 .gitignore / .nojekyll                   ← Ignore generated output / serve dashboard as static files
│
├── 📊 dashboard/
│   ├── index.html                              ← Interactive BI dashboard (GitHub Pages)
│   ├── data.js                                 ← Dashboard data, GENERATED from the gold layer
│   ├── export_dashboard_data.sql               ← Regenerates data.js (run by run_pipeline.sql)
│   └── preview.png                             ← Screenshot used in this README
│
├── 🧱 Data Warehouse/
│   │
│   ├── scripts/                                ← ETL Scripts for Bronze → Silver → Gold
│   │   ├── bronze/
│   │   │   ├── ddl_bronze.sql                  ← Create Bronze Layer Tables
│   │   │   ├── proc_load_bronze.sql            ← Server-side load procedure (path parameter)
│   │   │   └── load_bronze_client.sql          ← Client-side \copy load (no superuser needed)
│   │   │
│   │   ├── silver/
│   │   │   ├── ddl_silver.sql                  ← Create Cleaned Silver Layer Tables
│   │   │   └── proc_load_silver.sql            ← Transform Bronze → Silver
│   │   │
│   │   └── gold/
│   │       ├── ddl_gold.sql                    ← Create Final Fact & Dimension tables (keys + indexes)
│   │       └── proc_load_gold.sql              ← Load Silver → Gold star schema
│   │
│   ├── tests/                                  ← Data Quality & Validation Scripts
│   │   ├── dq_framework.sql                    ← Automated quality gate (24 checks)
│   │   ├── quality_checks_gold.sql             ← Gold Layer Validation Tests
│   │   └── quality_checks_silver.sql           ← Silver Layer Validation Tests
│   │
│   ├── docs/                                   ← Architecture, Models & Pipeline Diagrams
│   │   ├── Analysing Source System.png         ← Source System Exploration
│   │   ├── data_architecture.png               ← Full Data Architecture Overview
│   │   ├── data_catalog.md                     ← Documentation for All Tables & Columns
│   │   ├── data_flow.png                       ← End-to-End Data Flow Diagram
│   │   ├── data_integration.png                ← ERP + CRM Integration Overview
│   │   ├── data_layers.pdf                     ← Bronze, Silver, Gold Explanation
│   │   ├── data_model.png                      ← Data Warehouse Star Schema
│   │   ├── ETL.png                             ← ETL Pipeline Overview
│   │   ├── Mesh_Architecture_Layers.png        ← Data Mesh Architecture Layers
│   │   └── naming_conventions.md               ← Standards for Naming Tables & Columns
│   │
│   └── row_dataset/                            ← Raw ERP & CRM Source System Data
│       ├── source_erp/
│       │   ├── CUST_AZ12.csv                   ← ERP Customer Data
│       │   ├── LOC_A101.csv                    ← ERP Location Data
│       │   └── PX_CAT_G1V2.csv                 ← ERP Product/Category Data
│       │
│       └── source_crm/
│           ├── cust_info.csv                   ← CRM Customer Info
│           ├── prd_info.csv                    ← CRM Product Info
│           └── sales_details.csv               ← CRM Sales Transactions
│
└── 📊 EDA + Advanced Data Analysis/
    │
    ├── Data Analysis.png                        ← EDA Output Summary Diagram
    │
    ├── scripts/                                 ← All SQL Scripts for Analysis
    │   ├── 00_init_database.sql                 ← Initialize Analysis Schema
    │   ├── 01_database_exploration.sql          ← Explore Tables & Metadata
    │   ├── 02_dimensions_exploration.sql        ← Explore Dimension Tables
    │   ├── 03_date_range_exploration.sql        ← Explore Date Ranges
    │   ├── 04_measures_exploration.sql          ← Explore Key Business Metrics
    │   ├── 05_magnitude_analysis.sql            ← Magnitude-Level Analysis
    │   ├── 06_ranking_analysis.sql              ← Ranking & Ordering Analysis
    │   ├── 07_change_over_time_analysis.sql     ← Trend + Time-Based Analysis
    │   ├── 08_cumulative_analysis.sql           ← Running Totals & Rolling Sums
    │   ├── 09_performance_analysis.sql          ← Performance & KPI Insights
    │   ├── 10_part_to_whole_analysis.sql        ← Proportional Contribution Analysis
    │   ├── 11_data_segmentation.sql             ← Customer & Product Segmentation
    │   ├── 12_report_customers.sql              ← Generate Customer Report (Gold Layer)
    │   ├── 12_report_products.sql               ← Generate Product Report (Gold Layer)
    │   ├── 13_rfm_segmentation.sql              ← RFM scores + named customer segments
    │   ├── 14_cohort_retention.sql              ← Acquisition-cohort retention matrix
    │   ├── 15_market_basket_analysis.sql        ← Product affinity: support / confidence / lift
    │   ├── 16_pareto_abc_analysis.sql           ← 80/20 test + ABC product classes
    │   └── 17_churn_risk_analysis.sql           ← Churn risk vs each customer's own rhythm
    │
    └── dataset/                                 ← Output Reports from Gold Layer
        ├── gold.dim_customers.csv               ← Cleaned Customer Dimension
        ├── gold.dim_products.csv                ← Cleaned Product Dimension
        ├── gold.fact_sales.csv                  ← Cleaned Fact Sales Table
        ├── gold.report_customers.csv            ← Final Customer Analytics Report
        └── gold.report_products.csv             ← Final Product Analytics Report
```

---

# 🛠️ Key Features

### 🟩 Data Warehouse (Bronze → Silver → Gold)
- Raw data ingestion  
- Data profiling  
- Standardization & validation  
- Star schema modeling  
- Automated ETL procedures  
- Data quality tests  
- Complete documentation  

### 🟦 EDA + Advanced SQL Analytics
- Dimension exploration  
- Measures analysis  
- Ranking, segmentation  
- Time-series & cumulative trends  
- KPI calculations (Recency, AOV, Monthly Spend, etc.)  
- Customer & Product performance reports  

---

# 📊 Reports Generated

### 📘 Customer Report
Includes:
- Customer segments (VIP, Regular, New)
- Recency
- Lifespan
- Total orders, products, quantity, sales
- Avg order value
- Avg monthly spend  

### 📙 Product Report
Includes:
- Product segments (High Performer / Mid Range / Low Performer)
- Recency
- Lifespan
- Unique customers
- Avg selling price
- Monthly revenue  

---

# 🧬 Data Architecture Flow

```
RAW (ERP + CRM)
      ↓
BRONZE → Clean storage
      ↓
SILVER → Harmonized & Enriched Data
      ↓
GOLD → Final Fact + Dimension Tables
      ↓
ANALYTICS → Reports, KPIs, Dashboards
```

---

# 📁 Important Files

### 🔹 Data Warehouse Scripts

```
bronze/
    ddl_bronze.sql
    proc_load_bronze.sql
silver/
    ddl_silver.sql
    proc_load_silver.sql
gold/
    ddl_gold.sql
    proc_load_gold.sql
```

### 🔹 EDA SQL Scripts

```
00_init_database.sql  
01_database_exploration.sql  
02_dimensions_exploration.sql  
...  
12_report_customers.sql  
12_report_products.sql 
```

---

# 📈 Key Outcomes

- Built a fully functional SQL Data Warehouse  
- Designed & implemented ETL pipelines  
- Performed advanced SQL analytics  
- Designed star schema (Fact + Dimensions)  
- Developed customer & product analytical reports  
- Demonstrated real-world Data Engineer + Analyst workflow  

---

# 🎓 What I Will Learn

- How to design a Data Warehouse from scratch  
- How to build ETL pipelines (Bronze → Silver → Gold)  
- How to clean & transform raw data  
- How to write advanced SQL analytical scripts  
- How to generate customer & product insights using SQL  
- How to document a real-world data engineering project 

---

# 📥 Clone This Repository
```
git clone https://github.com/Shehrya670/Advance-SQL-Data-Warehouse-Analytics.git
cd Advance-SQL-Data-Warehouse-Analytics
```

---

# 🏁 How to Run This Project

**Requirements:** PostgreSQL 13+ (tested on 17 and 18) and the `psql` client (installed with PostgreSQL; on Windows it lives in `C:\Program Files\PostgreSQL\<version>\bin`).

### Option A: build everything with one command (recommended)
Run from the **repository root** (the CSV paths are relative to it):
```bash
createdb -U postgres DataWarehouse
psql -U postgres -d DataWarehouse -f run_pipeline.sql
```
This creates the schemas, loads the raw CSVs into **bronze**, cleans them into **silver**, loads the **gold** star schema, runs the **data-quality gate**, creates all **report views** and regenerates the **dashboard data** (`dashboard/data.js`). It stops at the first error.
The example analyses inside scripts 12–17 are written to `analytics_output.txt`.
Re-running it rebuilds the warehouse but keeps the load log and quality-check history.

Then explore:
```sql
SELECT * FROM gold.report_customer_rfm LIMIT 10;
SELECT * FROM dq.v_latest_results;      -- quality-check results
SELECT * FROM etl.v_last_load;          -- rows + duration per table
SELECT * FROM dq.v_run_history;         -- pass / warn / fail per pipeline run
SELECT * FROM etl.v_load_history;       -- load volumes and durations over time
```

### Option B: step by step (pgAdmin / any SQL client)
1. `Data Warehouse/scripts/init_database.sql`: schemas + ETL log
2. `bronze/ddl_bronze.sql`, `bronze/proc_load_bronze.sql`
3. `silver/ddl_silver.sql`, `silver/proc_load_silver.sql`
4. Load bronze with **either**
   `CALL bronze.load_bronze('<absolute path>/Data Warehouse/row_dataset');` (needs superuser and a path on the DB server),
   **or** `psql -f "Data Warehouse/scripts/bronze/load_bronze_client.sql"` from the repo root.
5. `CALL silver.load_silver();`
6. `gold/ddl_gold.sql`, `gold/proc_load_gold.sql`, then `CALL gold.load_gold();`
7. `tests/dq_framework.sql`, then `SELECT * FROM dq.run_checks(); CALL dq.assert_passed();`
8. Any script in `EDA + Advanced Data Analysis/scripts/` (01 → 17)
9. Optional: `psql -f dashboard/export_dashboard_data.sql` from the repo root to refresh the dashboard data

### Option C: analytics only (no warehouse build)
Load the exported gold CSVs into a **separate** database. Don't run it inside `DataWarehouse`, where it would replace the pipeline's gold layer:
```bash
createdb -U postgres DataWarehouseAnalytics
psql -U postgres -d DataWarehouseAnalytics -f "EDA + Advanced Data Analysis/scripts/00_init_database.sql"
```

### Dashboard
**Live:** https://shehrya670.github.io/Advance-SQL-Data-Warehouse-Analytics/dashboard/

Or open [`dashboard/index.html`](dashboard/index.html) locally in a browser; no server is needed.

The numbers come from `dashboard/data.js`, which `run_pipeline.sql` regenerates from the gold layer on every run (or run `psql -d DataWarehouse -f dashboard/export_dashboard_data.sql` from the repo root). Commit the updated `data.js` and GitHub Pages republishes the dashboard.

---

# 🔍 Advanced Analytics Pack

Each script creates a reusable `gold.report_*` view and ends with example business questions.
Time-based metrics are measured against the **last order date in the data** (the dataset ends in Jan 2014), not today's date.

| Script | View | Technique | Headline finding |
|--------|------|-----------|------------------|
| 13_rfm_segmentation | `gold.report_customer_rfm` | NTILE quintiles + business thresholds for skewed frequency | **At Risk** customers are 10.5% of customers but **22.8% of revenue** |
| 14_cohort_retention | `gold.report_cohort_retention` | First-purchase cohorts, `FILTER` aggregation | No 2011 customer returned within a year, yet **92%** of the 2011-Q4 cohort came back in months 13–24 |
| 15_market_basket_analysis | `gold.report_product_affinity` | Self-join on orders → support, confidence, **lift** | Touring Tire + Touring Tire Tube are bought together **16× more** than chance |
| 16_pareto_abc_analysis | `gold.report_product_abc` | Running-total window functions | **27%** of products earn 80% of revenue; **28%** of customers generate 80% |
| 17_churn_risk_analysis | `gold.report_customer_churn_risk` | `LAG()` inter-purchase gaps per customer | Churn judged against each customer's **own** buying rhythm instead of one fixed cut-off |

---

# 🛡️ Data Quality Framework

`Data Warehouse/tests/dq_framework.sql` turns the manual quality-check scripts into an automated test suite:

- **`dq.checks`**: a registry. Each check is a SQL query returning the *failing* rows, plus a layer and a severity (`error` / `warn`).
- **`dq.run_checks()`**: runs every check and stores the results in **`dq.check_results`**, which is kept across pipeline runs (`dq.v_run_history` summarises each run).
- **`dq.assert_passed()`**: raises an exception if any `error` check failed, so the pipeline halts.

Coverage: primary-key uniqueness, trimmed text, standardized vocabularies, date ordering, `sales = quantity × price`, birthdate ranges, orphaned fact rows, and **row + revenue reconciliation** between layers. Current run: **21 pass, 3 warnings** (known gaps in the source data: 19 unparseable order dates, 7 products without a category, 337 customers without a country).

Adding a check is a single `INSERT INTO dq.checks`.

---

# 🐞 Fixes in v2

| # | Problem | Fix |
|---|---------|-----|
| 1 | Load procedures caught every error, printed a notice and **reported success**, so silver "completed" on empty tables | Errors are re-raised; failed loads fail loudly |
| 2 | Hard-coded `D:\file.csv` paths; server-side `COPY` needs superuser | Path parameter + a client-side `\copy` loader + one-command runner |
| 3 | `DROP SCHEMA` without `CASCADE` fails on every re-run | `CASCADE` |
| 4 | `12_report_customers`: missing comma (`total_products lifespan`) **dropped `total_products`** and filled `lifespan` with product counts | Fixed; the exported CSV is regenerated |
| 5 | Customers without a birthdate were put in age group "50 and above" | New `Unknown` group |
| 6 | Recency measured from `CURRENT_DATE`: every customer ~160 months | Measured from the last date in the data |
| 7 | Exported gold CSVs had **corrupted accented names** (`Andrés` → `Andr├®s`) | Re-exported as clean UTF-8 |
| 8 | `00_init_database.sql` (step 1 in the old README) crashes inside the warehouse DB because gold objects there are views | Documented as a separate standalone DB, `CASCADE`, relative `\copy` paths |
| 9 | Silver: possible division by zero when deriving price; price derived from the *uncorrected* sales value; invalid `YYYYMMDD` integers crash the load | `NULLIF`, corrected-value derivation, safe `fn_int_to_date()` |
| 10 | Birthdates before 1924 passed silver although the silver test expects them removed | Set to NULL (15 rows) |
| 11 | Subqueries without an alias fail on PostgreSQL < 16 | Aliases added |
| 12 | Overlapping cost buckets (`BETWEEN 100 AND 500` / `BETWEEN 500 AND 1000`), integer division in averages, typos, a "monthly" comment on a yearly query | Corrected |
| 13 | Data catalog used SQL Server types (`NVARCHAR`), a non-existent `maintenance_required` column and truncated descriptions | Corrected; new views and operational schemas documented |
| 14 | Gold layer was views: surrogate keys recomputed by every query, no key constraints or indexes | Physical tables with primary / unique / foreign keys and indexes, loaded by `gold.load_gold()` |
| 15 | Quality-check results and the load log were wiped on every pipeline run | Both are kept across runs; history views added |
| 16 | Dashboard numbers were a one-off snapshot | `dashboard/export_dashboard_data.sql` regenerates them from the warehouse on every run |

The gold fact table is **byte-for-byte identical** to the original output (verified by hash); only the fixes above change results.

---

# ⭐ Project Highlights (for Resume / Portfolio)

- Real-world **Data Engineering + Analytics** workflow  
- End-to-end SQL project (**Data Warehousing + EDA + Advanced Data Analysis**)
- Realistic **ETL + Data Modeling** experience  
- Clean architecture & documentation  
- Retail analytics insights  
- Strong **Analytics + Business Insights** generation  
- Showcases SQL expertise at scale
- **Production habits:** one-command build, automated quality gate, audit logging, layer-to-layer reconciliation
- **Advanced analytics:** RFM, cohorts, market-basket lift, Pareto/ABC, rhythm-based churn risk, all in pure SQL

---

# 📑 License  
MIT License — see `LICENSE` file.

---

# ⚠️ Dataset Disclaimer  
All datasets used are **dummy, synthetic, or public**, intended only for learning and portfolio demonstration.  
No real customer or company data is used.

---

## 🧑‍💻 Author

**👤 Harsh Belekar**  
📍 Data Analyst | Python Developer | SQL | Power BI | Excel | Data Visualization  
📬 [LinkedIn](https://www.linkedin.com/in/harshbelekar) | 🔗[GitHub](https://github.com/Harsh-Belekar)

📧 [harshbelekar74@gmail.com](mailto:harshbelekar74@gmail.com)

📂 Original project: [Harsh-Belekar/Advance-SQL-Project-Data-Warehousing-EDA-Advanced-Data-Analytics](https://github.com/Harsh-Belekar/Advance-SQL-Project-Data-Warehousing-EDA-Advanced-Data-Analytics)

---

⭐ *If you found this project helpful, feel free to star the repo and connect with me for collaboration!*
