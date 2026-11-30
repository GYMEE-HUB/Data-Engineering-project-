# Olist Data Engineering Pipeline

An end-to-end Data Engineering project built using **Snowflake, dbt, Apache Airflow, and Docker**.

The project demonstrates how to load, transform, validate, and orchestrate e-commerce data through a structured data pipeline.

## Project Overview

The goal of this project is to build a reliable data pipeline for the Olist e-commerce dataset.

The pipeline separates raw data, staging transformations, and analytical fact tables. dbt handles data transformations and quality tests, while Apache Airflow orchestrates the workflow.

## Architecture

```text
Olist Dataset (CSV)
        |
        v
Snowflake - RAW
        |
        v
dbt - STAGING
        |
        v
dbt - MARTS
        |
        +-------------------+
        |                   |
        v                   v
Fact Order Items      Fact Payments
        |                   |
        +---------+---------+
                  |
                  v
           dbt Data Tests
                  |
                  v
          Apache Airflow
                  |
                  v
           Pipeline SUCCESS
```

## Technology Stack

| Technology | Purpose |
|---|---|
| Snowflake | Cloud data warehouse |
| dbt Core | Data transformation and modeling |
| dbt-snowflake | Snowflake adapter for dbt |
| Apache Airflow | Workflow orchestration and scheduling |
| Docker | Containerized execution environment |
| SQL | Data transformation and validation |
| Python | Airflow DAG development |

## Data Layers

### 1. RAW

- Stores the source Olist data in Snowflake.
- Source table: `OLIST_DB.RAW.OLIST_RAW`.

### 2. STAGING

- Applies initial data preparation.
- Removes exact duplicate records using `SELECT DISTINCT`.
- Creates the staging model: `STG_OLIST`.

### 3. MARTS

Two analytical fact tables are created:

**FACT_ORDER_ITEMS**
- Grain: One row per order item.
- Unique key: `ORDER_ID` + `ORDER_ITEM_ID`.
- Contains product, seller, price, freight, cost, and profit information.

**FACT_PAYMENTS**
- Grain: One row per payment record.
- Unique key: `ORDER_ID` + `PAYMENT_SEQUENTIAL`.
- Contains payment type, installments, and payment value.

Separating order items and payments helps prevent duplicated payment values when analyzing orders with multiple items.

## Data Quality

Custom dbt tests were implemented to validate the transformed data:

- Unique order item combinations.
- Unique payment combinations.
- Non-negative order values.
- Non-negative payment values.
- Not-null checks on important key columns.

The project successfully passed all configured dbt tests.

## Airflow Orchestration

An Airflow DAG named `olist_dbt_pipeline` orchestrates the dbt workflow.

**Task:**
- `dbt_build`: Executes `dbt build` against the Olist dbt project.

**Scheduling:**
- Daily schedule using `@daily`.
- Catchup disabled.
- Manual triggering is also supported.

The DAG was successfully executed, and both the DAG run and `dbt_build` task reached the `SUCCESS` state.

## Project Structure

```text
olist_dbt_project/
│
├── models/
│   ├── staging/
│   │   ├── sources.yml
│   │   └── stg_olist.sql
│   │
│   ├── marts/
│   │   ├── fact_order_items.sql
│   │   ├── fact_payments.sql
│   │   └── schema.yml
│   │
│   └── example/
│
├── macros/
│   └── generate_schema_name.sql
│
├── tests/
│   ├── test_unique_order_items.sql
│   ├── test_unique_payments.sql
│   ├── test_non_negative_order_values.sql
│   └── test_non_negative_payment_values.sql
│
└── dbt_project.yml
```

The Airflow DAG is maintained in the separate Airflow project directory:

```text
airflow/
└── dags/
    └── olist_dbt_pipeline.py
```

## Running the dbt Project

After configuring a valid Snowflake profile:

```bash
dbt debug
```

Run all models and tests:

```bash
dbt build
```

## Running Airflow

Start the Airflow services from the Airflow project directory:

```bash
docker compose up -d
```

Open the Airflow web interface:

```text
http://localhost:8080
```

Find and trigger:

```text
olist_dbt_pipeline
```

## Security Notes

- Snowflake credentials and private keys must never be committed to GitHub.
- Local `profiles.yml` files containing credentials must remain private.
- Private key files and secret configuration files must be excluded from version control.

## Project Outcome

This project demonstrates practical experience with:

- Cloud data warehousing.
- SQL-based data transformation.
- Dimensional data modeling.
- Data quality testing.
- Workflow orchestration.
- Docker-based development environments.
- Automated daily pipeline scheduling.
