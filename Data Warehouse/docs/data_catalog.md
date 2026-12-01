# Data Catalog for Gold Layer

## Overview
> Database: PostgreSQL. The dimension and fact tables are **physical tables** (`scripts/gold/ddl_gold.sql`) loaded from silver by `CALL gold.load_gold();` (`scripts/gold/proc_load_gold.sql`). Surrogate keys are assigned in a fixed order on each load; primary, unique and foreign keys are enforced.

The Gold Layer is the business-level data representation, structured to support analytical and reporting use cases. It consists of **dimension tables** and **fact tables** for specific business metrics.

---

### 1. **gold.dim_customers**
- **Purpose:** Stores customer details enriched with demographic and geographic data.
- **Columns:**

| Column Name      | Data Type     | Description                                                                                   |
|------------------|---------------|-----------------------------------------------------------------------------------------------|
| customer_key     | INT           | Surrogate key uniquely identifying each customer record in the dimension table.               |
| customer_id      | INT           | Unique numerical identifier assigned to each customer.                                        |
| customer_number  | VARCHAR(50)  | Alphanumeric identifier representing the customer, used for tracking and referencing.         |
| first_name       | VARCHAR(50)  | The customer's first name, as recorded in the system.                                         |
| last_name        | VARCHAR(50)  | The customer's last name or family name.                                                     |
| country          | VARCHAR(50)  | The country of residence for the customer (e.g., 'Australia'); 'n/a' when unknown.            |
| marital_status   | VARCHAR(50)  | The marital status of the customer (e.g., 'Married', 'Single').                              |
| gender           | VARCHAR(50)  | The gender of the customer (e.g., 'Male', 'Female', 'n/a').                                  |
| birthdate        | DATE          | Date of birth (YYYY-MM-DD). NULL when missing, in the future or before 1924 (implausible).   |
| create_date      | DATE          | The date when the customer record was created in the CRM system.                              |

---

### 2. **gold.dim_products**
- **Purpose:** Provides information about the products and their attributes.
- **Columns:**

| Column Name         | Data Type     | Description                                                                                   |
|---------------------|---------------|-----------------------------------------------------------------------------------------------|
| product_key         | INT           | Surrogate key uniquely identifying each product record in the product dimension table.         |
| product_id          | INT           | A unique identifier assigned to the product for internal tracking and referencing.            |
| product_number      | VARCHAR(50)  | A structured alphanumeric code representing the product, often used for categorization or inventory. |
| product_name        | VARCHAR(50)  | Descriptive name of the product, including key details such as type, color, and size.         |
| category_id         | VARCHAR(50)  | A unique identifier for the product's category, linking to its high-level classification.     |
| category            | VARCHAR(50)  | The broader classification of the product (e.g., Bikes, Components) to group related items.  |
| subcategory         | VARCHAR(50)  | A more detailed classification of the product within the category, such as product type.      |
| maintenance         | VARCHAR(50)  | Indicates whether the product requires maintenance (e.g., 'Yes', 'No').                       |
| cost                | INT           | The cost or base price of the product, measured in monetary units.                            |
| product_line        | VARCHAR(50)  | The specific product line or series to which the product belongs (e.g., Road, Mountain).      |
| start_date          | DATE          | The date when the current version of the product became available for sale.                   |

---

### 3. **gold.fact_sales**
- **Purpose:** Stores transactional sales data for analytical purposes.
- **Columns:**

| Column Name     | Data Type     | Description                                                                                   |
|-----------------|---------------|-----------------------------------------------------------------------------------------------|
| order_number    | VARCHAR(50)  | A unique alphanumeric identifier for each sales order (e.g., 'SO54496').                      |
| product_key     | INT           | Surrogate key linking the order to the product dimension table.                               |
| customer_key    | INT           | Surrogate key linking the order to the customer dimension table.                              |
| order_date      | DATE          | The date when the order was placed.                                                           |
| shipping_date   | DATE          | The date when the order was shipped to the customer.                                          |
| due_date        | DATE          | The date when the order payment was due.                                                      |
| sales_amount    | INT           | The total monetary value of the sale for the line item, in whole currency units (e.g., 25).   |
| quantity        | INT           | The number of units of the product ordered for the line item (e.g., 1).                       |
| price           | INT           | The price per unit of the product for the line item, in whole currency units (e.g., 25).      |

---

### 4. Analytical report views
Created by the scripts in `EDA + Advanced Data Analysis/scripts/` (all built automatically by `run_pipeline.sql`).
Time-based metrics (recency, days since last order) are measured against the **last order date in the data**, not today's date, because the dataset ends in January 2014.

| View | Grain | Script | What it answers |
|------|-------|--------|-----------------|
| gold.report_customers | 1 row per customer | 12_report_customers.sql | Orders, sales, products, lifespan, recency, AOV, monthly spend, VIP/Regular/New segment, age group |
| gold.report_products | 1 row per product | 12_report_products.sql | Orders, revenue, customers, lifespan, recency, High/Mid/Low performer segment |
| gold.report_customer_rfm | 1 row per customer | 13_rfm_segmentation.sql | R/F/M scores (1-5) and a named segment (Champions, At Risk, Lost, ...) |
| gold.report_cohort_retention | 1 row per cohort month x months since first purchase | 14_cohort_retention.sql | What % of each acquisition cohort is still buying N months later |
| gold.report_product_affinity | 1 row per product pair (>= 30 shared orders) | 15_market_basket_analysis.sql | Support, confidence and lift: which products are bought together |
| gold.report_product_abc | 1 row per product | 16_pareto_abc_analysis.sql | Revenue rank, cumulative share and A/B/C class |
| gold.report_customer_churn_risk | 1 row per customer | 17_churn_risk_analysis.sql | Customer's own purchase rhythm, overdue ratio, churn status |

---

### 5. Operational schemas

| Object | Purpose |
|--------|---------|
| etl.load_log / etl.v_last_load / etl.v_load_history | Row count and duration of every table load (bronze, silver, gold), per batch; kept across pipeline runs |
| dq.checks | Registry of automated data quality checks (layer, severity, SQL returning failing rows) |
| dq.check_results / dq.v_latest_results / dq.v_run_history | Every quality-check result (PASS / WARN / FAIL), kept across pipeline runs; one summary row per run |
