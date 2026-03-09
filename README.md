# Matillion → dbt Migration: Service Confirmation Pipeline

This project demonstrates the migration of an ETL pipeline from
**Matillion** to **dbt** using **PostgreSQL**.

The original pipeline contained multiple sequential jobs that wrote to
the same target table using a combination of **UPSERT** and
**UPDATE-only** operations.

This repository recreates the same logic using a **layered dbt
architecture** while preserving execution order and update precedence.

------------------------------------------------------------------------

# Architecture Overview

``` mermaid
flowchart LR
A[Excel Source Files] --> B[Python Script: excel_to_csv.py]
B --> C[CSV Seed Files]
C --> D[Bronze Models]
D --> E[Silver Transformation]
E --> F[Gold Fact Table]
```
# Matillion Transformation Flow

``` mermaid
flowchart LR

T1[Transformation 1<br>Initial Upsert]
T2[Transformation 2<br>Additional Upsert]
T3[Transformation 3<br>Update Existing Records]
T4[Transformation 4<br>Final Alignment Update]

T1 --> T2
T2 --> T3
T3 --> T4
```
------------------------------------------------------------------------

# dbt Migration Strategy

```mermaid
flowchart TD

subgraph Bronze_Layer
    S1[br_stg1_hdr]
    S2[br_stg2_itm]
    S3[br_stg3_sk]
    S4[br_stg4_align]
end

subgraph Silver_Layer
    B[base_upsert<br>FULL OUTER JOIN]
end

subgraph Gold_Layer
    F[f_service_confirmation]
end

S1 --> B
S2 --> B

B --> F
S3 --> F
S4 --> F
```

------------------------------------------------------------------------

# Data Modeling Layers

## Bronze Layer

Loads raw staging data.

Models:

-   br_stg1_hdr
-   br_stg2_itm
-   br_stg3_sk
-   br_stg4_align

``` mermaid
flowchart LR

stg1[stg1_hdr.csv] --> br1[br_stg1_hdr]
stg2[stg2_itm.csv] --> br2[br_stg2_itm]
stg3[stg3_sk.csv] --> br3[br_stg3_sk]
stg4[stg4_align.csv] --> br4[br_stg4_align]
```

------------------------------------------------------------------------

## Silver Layer

`int_service_confirmation_joined`

Responsibilities:

-   Combine HDR and ITM jobs
-   Handle UPSERT logic
-   Preserve records from either job using `FULL OUTER JOIN`

``` mermaid
flowchart LR

br1[br_stg1_hdr]
br2[br_stg2_itm]

br1 --> join[int_service_confirmation_joined]
br2 --> join
```

------------------------------------------------------------------------

## Gold Layer

`f_service_confirmation`

Applies final **update precedence**.

Priority order:

    stg4_align  (highest priority)
    stg3_sk
    base_upsert (stg1 + stg2)

``` mermaid
flowchart LR

base[int_service_confirmation_joined]

s3[br_stg3_sk]
s4[br_stg4_align]

base --> final[f_service_confirmation]
s3 --> final
s4 --> final
```

------------------------------------------------------------------------

# Column Resolution Logic

Final values follow priority override rules.

``` sql
COALESCE(
    stg4_align.column,
    stg3_sk.column,
    base.column
)
```

This ensures the **latest job in the original Matillion pipeline wins**.

------------------------------------------------------------------------

# Source Data Workflow

Excel files simulate upstream system outputs.

    Source-files/
    ├── stg1_hdr.xlsx
    ├── stg2_itm.xlsx
    ├── stg3_sk.xlsx
    └── stg4_align.xlsx

These are converted into CSV files using a Python script.

``` mermaid
flowchart LR

excel[Excel Files] --> script[excel_to_csv.py]
script --> csv[CSV Files]
csv --> seeds[dbt Seeds]
```

Converted files are placed into:

    seeds/
    ├── stg1_hdr.csv
    ├── stg2_itm.csv
    ├── stg3_sk.csv
    ├── stg4_align.csv

------------------------------------------------------------------------

# Repository Structure

    dbt-upsert-update-logic

    dbt_project/
    │
    ├── models
    │   ├── bronze
    │   │   br_stg1_hdr.sql
    │   │   br_stg2_itm.sql
    │   │   br_stg3_sk.sql
    │   │   br_stg4_align.sql
    │   │
    │   ├── silver
    │   │   int_service_confirmation_joined.sql
    │   │
    │   └── gold
    │       f_service_confirmation.sql
    │
    ├── seeds
    │   stg1_hdr.csv
    │   stg2_itm.csv
    │   stg3_sk.csv
    │   stg4_align.csv
    │
    ├── macros
    │   generate_schema_name.sql
    │
    └── dbt_project.yml

    Source-files/
    excel_to_csv.py
    validation_queries.sql
    README.md

------------------------------------------------------------------------

# Running the Project

Install dependencies:

``` bash
pip install dbt-postgres pandas openpyxl
```

Convert Excel files:

``` bash
python excel_to_csv.py
```

Load seed data:

``` bash
dbt seed
```

Run transformations:

``` bash
dbt run
```

------------------------------------------------------------------------

# Test Scenarios

Seed datasets include multiple scenarios for validating update behavior.

  Scenario                 Expected Behavior
  ------------------------ ---------------------------
  Row only in stg1         Insert
  Row in stg1 + stg2       Upsert
  Row updated by stg3      Update override
  Row overridden by stg4   Highest priority override
  Row only in stg3         Should NOT insert
  Row only in stg4         Should NOT insert

------------------------------------------------------------------------

# Technologies

-   dbt
-   PostgreSQL
-   Python
-   SQL
-   Mermaid diagrams

------------------------------------------------------------------------

# Purpose

This project demonstrates how a **Matillion ETL pipeline can be migrated
to dbt** while preserving:

-   execution order
-   update precedence
-   transformation logic

The result is a **fully version-controlled, testable, and modular
pipeline architecture**.
