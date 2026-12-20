# E-Commerce Data Analytics | SQL Server, Python & Power BI

An end-to-end E-Commerce Data Analytics project that transforms raw transactional data into a structured analytical data warehouse and interactive business intelligence dashboards.

The project uses the Brazilian E-Commerce Public Dataset by Olist to analyze sales performance, customer behavior, product trends, seller performance, payments, and delivery operations.

## Project Overview

The objective of this project is to build an end-to-end analytics solution that demonstrates how raw business data can be transformed into meaningful insights to support data-driven decision-making.

The project follows a structured workflow:

**Python → Data Cleaning → SQL Server Data Warehouse → SQL Analytics → Power BI Dashboards**

## Tech Stack

| Technology | Purpose |
|---|---|
| Python | Exploratory Data Analysis and data cleaning |
| Pandas | Data manipulation and preprocessing |
| Jupyter Notebook | Analysis and documentation |
| Microsoft SQL Server | Data storage and warehouse development |
| SQL | Data transformation, validation, and analytical queries |
| Power BI | Interactive dashboards and visualization |
| DAX | Business metrics and KPI calculations |
| Power Query | Data preparation for reporting |

## Project Workflow

### 1. Exploratory Data Analysis (Python)

- Explored the raw datasets to understand their structure and relationships.
- Investigated missing values, duplicate records, and data quality issues.
- Analyzed data distributions and identified potential inconsistencies.
- Used Pandas for data inspection and analysis.

### 2. Data Cleaning and Preparation

- Investigated missing values across datasets.
- Applied appropriate data-cleaning techniques.
- Handled data type inconsistencies.
- Prepared cleaned datasets for SQL Server integration.

### 3. SQL Server Data Warehouse

Designed and implemented a structured analytical data warehouse using a dimensional modeling approach.

**Dimension Tables**
- dim_customer
- dim_date
- dim_product
- dim_seller

**Fact Tables**
- fact_orders
- fact_order_items
- fact_payments
- fact_reviews

The warehouse supports analytical queries across customers, orders, products, sellers, payments, and reviews.

### 4. SQL Analytics and Data Validation

- Developed SQL queries to analyze business performance.
- Created analytical views for reporting.
- Implemented joins, aggregations, and calculated business metrics.
- Validated table row counts and foreign key relationships.
- Checked data consistency between fact and dimension tables.

### 5. Power BI Dashboards

Developed interactive dashboards to present business performance and analytical findings.

The dashboards cover:
- Sales and revenue performance
- Order trends and customer analysis
- Product and seller performance
- Payment and delivery-related insights

Used different visualizations, KPI cards, and interactive filters to make business insights accessible.

## Data Validation

The final analytical warehouse contains the following records:

| Table | Row Count |
|---|---:|
| fact_orders | 99,441 |
| fact_order_items | 112,650 |
| fact_payments | 103,886 |
| fact_reviews | 99,224 |

Foreign key validation was performed across the relevant fact tables, with zero NULL foreign key values in the validated relationships.

## Dataset

**Brazilian E-Commerce Public Dataset by Olist**

Source: [Olist E-Commerce Dataset – Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

The dataset contains anonymized Brazilian e-commerce transactions and related information, including customers, orders, products, sellers, payments, reviews, and geolocation.

**Note:** The original dataset files are not included in this GitHub repository because of their large file size. They can be downloaded directly from the Kaggle source linked above.

To reproduce the project:

1. Download the dataset from Kaggle.
2. Extract the CSV files.
3. Place the files in the appropriate local dataset directory.
4. Follow the Python notebooks and SQL scripts to reproduce the data preparation and analytical workflow.

The dataset is intentionally excluded from version control.

## Key Skills Demonstrated

- Exploratory Data Analysis (EDA)
- Data Cleaning and Preprocessing
- SQL Server Database Development
- Dimensional Data Modeling
- Fact and Dimension Table Design
- SQL Joins, Aggregations, and Analytical Views
- Data Quality Checks and Validation
- Power BI Dashboard Development
- DAX and Business KPI Analysis
- Translating Business Requirements into Data Insights

## Project Objective

This project demonstrates practical skills across the data analytics lifecycle, from raw data exploration and preparation to warehouse development and business intelligence reporting.

It reflects a hands-on approach to solving business problems through data engineering fundamentals, SQL analytics, and visualization.

---

## 👩‍💻 About Me

Hi! I'm **Riya Avasthi**, a Computer Engineering graduate with an interest in Data Engineering, SQL, and building data-driven solutions.

I enjoy working with data, solving practical problems, and developing systems that transform raw information into meaningful insights.

I'm continuously learning and building practical projects to strengthen my understanding of data engineering concepts and real-world industry workflows.

**Let's Connect:**

- GitHub: [Riya-Avasthi](https://github.com/Riya-Avasthi)
- LinkedIn: [Connect with me on LinkedIn](https://www.linkedin.com/in/riya-avasthi/)
