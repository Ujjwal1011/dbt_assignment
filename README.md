# StreamCart dbt Project

This repository contains the dbt Core project for the StreamCart analytics scenario. It models raw StreamCart order and product data into documented staging, intermediate, core mart, and reporting mart layers.

## Project overview

The project follows this lineage:

```text
Sources → Staging → Intermediate → Marts → Reporting
```

- `models/staging`: cleans and standardizes raw order and product records.
- `models/intermediate`: enriches order lines and summarizes customers.
- `models/marts/core`: publishes reusable business marts.
- `models/marts/reporting`: publishes reporting-ready summaries and pivots.
- `seeds`: contains small reference datasets for channel and country enrichment.
- `tests`: contains singular data quality checks.
- `macros`: contains reusable business logic and custom generic tests.
- `snapshots`: tracks slowly changing product records.

## Warehouse requirements

This project is built for dbt Core with Snowflake.

Required local tools:

- Python virtual environment with dbt installed
- `dbt-core`
- `dbt-snowflake`
- Access to a Snowflake account, database, warehouse, schema, and role

The project expects the raw source tables declared in `models/staging/sources.yml` to exist in Snowflake before running transformations.

## Configure `profiles.yml` locally

Do not commit `profiles.yml`. It is ignored by `.gitignore` because it contains connection details.

Create or update your local dbt profile at:

```text
~/.dbt/profiles.yml
```

Example structure:

```yaml
dbt_assignment:
  target: dev
  outputs:
    dev:
      type: snowflake
      account: <your_account>
      user: <your_user>
      password: <your_password>
      role: <your_role>
      database: <your_database>
      warehouse: <your_warehouse>
      schema: <your_schema>
      threads: 1
      client_session_keep_alive: false
```

Use environment variables or another secure local secret approach where possible.

## How to run the project tasks

Install packages:

```bash
dbt deps
```

Validate project configuration:

```bash
dbt debug
dbt parse --no-partial-parse
```

Load seed files:

```bash
dbt seed
```

Run staging and marts:

```bash
dbt run
```

Run incremental models with a full refresh baseline:

```bash
dbt run --select stg_orders fct_orders --full-refresh
dbt run --select stg_orders fct_orders
```

Run tests:

```bash
dbt test
```

Generate and serve documentation:

```bash
dbt docs generate
dbt docs serve
```

Run snapshots:

```bash
dbt snapshot
```

## Mart models

### Core marts

- `dim_customers`: customer-level dimension enriched with country reference data, revenue totals, average order value, customer segment, and recency metrics.
- `fct_orders`: incremental order-line fact table enriched with product attributes and channel reference data. It is clustered by `order_date` for Snowflake query performance.

### Reporting marts

- `category_revenue_pivot`: customer-level net revenue pivoted across product categories.
- `channel_performance_summary`: daily order, payment success, revenue, and most-used payment method metrics by channel.
- `channel_revenue_pivot`: daily net revenue pivoted into channel columns.
- `monthly_revenue_summary`: monthly successful-order revenue, discount, customer, and top-category summary.
- `product_performance`: product-level revenue, order count, inventory, and category revenue rank metrics.

## Hooks and documentation

The project includes:

- `on-run-start` audit logging into `dbt_run_log`
- `on-run-end` schema-level reporting grants
- `fct_orders` post-hooks for Snowflake clustering and prod-only reader grants
- rich model and column documentation
- a markdown docs block at `models/docs/streamcart_overview.md`

## Credential safety

The repository intentionally ignores local credentials and generated artifacts:

- `profiles.yml`
- `.env` and `.env.*`
- `*.key` and `*.pem`
- `target/`
- `logs/`
- `dbt_packages/`
- Python cache files

Before pushing, confirm credentials are not tracked:

```bash
git status --short
git ls-files | grep profiles.yml
```
