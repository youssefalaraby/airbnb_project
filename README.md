# Airbnb Analytics Engineering Project

An end-to-end analytics engineering project that transforms raw Airbnb-style booking, listing, and host datasets into tested analytical models and interactive Power BI dashboards.

The project demonstrates a layered data warehouse workflow using **Amazon S3, Snowflake, dbt, and Power BI**. It covers data profiling, transformation, dimensional modeling, analytics marts, data quality testing, and business-facing reporting.

> **Important:** The source datasets were provided without complete business documentation. Business definitions and assumptions are documented below and should not be interpreted as official Airbnb business rules.

## Architecture
<img width="3760" height="1640" alt="AdobeExpressPhotos_6632d38973ba47aa83805d4f4593bd05_CopyEdited" src="https://github.com/user-attachments/assets/86cab71b-7f11-487e-a3ae-a58c91db0dbf" />


### Architecture flow

1. **Source datasets** — CSV files for bookings, listings, and hosts.
2. **Amazon S3** — raw source-file storage.
3. **Snowflake Bronze** — source-aligned tables.
4. **dbt Silver** — cleaned and standardized models.
5. **dbt Gold** — a denormalized OBT and a dimensional star schema.
6. **Analytics marts** — business-focused aggregate tables built with dbt.
7. **Power BI** — interactive dashboards for booking, listing, and host performance.

## Technology Stack

| Technology | Role |
|---|---|
| Amazon S3 | Raw source data storage |
| Snowflake | Cloud data warehouse |
| dbt | SQL transformations, model dependencies, tests, and analytics modeling |
| SQL | Data profiling, transformation, validation, and aggregation |
| Jinja | Reusable, configuration-driven SQL generation in the OBT model |
| Power BI | Interactive business intelligence dashboards |

## Data Sources

The project uses three source entities:

| Entity | Approx. rows | Description | Primary/business key |
|---|---:|---|---|
| Bookings | 5,000 | Booking dates, nights, amounts, fees, and status | `BOOKING_ID` |
| Listings | 500 | Property attributes, location, capacity, and nightly price | `LISTING_ID` |
| Hosts | 200 | Host details, superhost flag, and response rate | `HOST_ID` |

### Source relationships

- One host can have many listings: `HOSTS.HOST_ID` → `LISTINGS.HOST_ID`.
- One listing can have many bookings: `LISTINGS.LISTING_ID` → `BOOKINGS.LISTING_ID`.
- The booking fact grain is **one row per booking**.

## Data Warehouse Design

### 1. Bronze Layer

The Bronze layer contains source-aligned tables:

- `BRONZE.BOOKINGS`
- `BRONZE.LISTINGS`
- `BRONZE.HOSTS`

The initial ingestion models use an incremental `CREATED_AT` watermark pattern.

**Incremental loading limitation:** the current filter uses `CREATED_AT` and a strict greater-than comparison. This is suitable only under an append-only assumption where new records always have a watermark greater than the current maximum. It does not capture updates to existing records when `CREATED_AT` stays unchanged, and late-arriving records at or below the watermark can be missed. A production CDC or reliable `UPDATED_AT` strategy would be needed for robust change capture.

### 2. Silver Layer

Silver models clean and standardize the Bronze data:

- `slv_bookings`
- `slv_listings`
- `slv_hosts`

Transformations include:

- Converting booking timestamps to booking dates.
- Trimming text attributes.
- Standardizing booking status values to lowercase.
- Calculating `TOTAL_BOOKING_CHARGES` as booking amount plus cleaning and service fees.

The Silver models are materialized as tables in this project.

### 3. Gold Layer

The Gold layer contains two complementary modeling approaches.

#### One Big Table (OBT)

`obt_airbnb_bookings`

A denormalized booking-level model joining booking, listing, and host attributes. The model uses Jinja configuration metadata to generate selected columns and joins.

The OBT was validated for:

- Booking-level row grain.
- Duplicate booking IDs.
- Missing joined attributes.
- Reconciliation of booking counts and monetary totals against Silver.

#### Dimensional Star Schema

| Model | Grain | Purpose |
|---|---|---|
| `fact_bookings` | One row per booking | Booking measures and dimension keys |
| `dim_date` | One row per calendar date | Calendar and time-based analysis |
| `dim_listings` | One row per listing | Property and location attributes |
| `dim_hosts` | One row per host | Host profile and service attributes |

The fact table contains:

- `BOOKING_ID`
- `DATE_KEY`
- `LISTING_KEY`
- `HOST_KEY`
- `NIGHTS_BOOKED`
- `BOOKING_AMOUNT`
- `CLEANING_FEE`
- `SERVICE_FEE`
- `TOTAL_BOOKING_CHARGES`
- `BOOKING_STATUS`

Surrogate keys are generated for the dimensions while retaining the original business IDs.

**Surrogate-key limitation:** the current `ROW_NUMBER()`-based keys are appropriate for this static practice dataset, but are not guaranteed to remain stable if the dimensions are rebuilt after source membership or ordering changes. A production implementation should use persistent key management or another stable surrogate-key strategy.

### 4. Analytics Marts

Three business-facing marts are built on top of the Gold models.

| Mart | Grain | Business purpose |
|---|---|---|
| `mart_booking_performance` | One row per booking month | Track booking volume, confirmed/cancelled bookings, booking amounts, charges, and cancellation rate over time |
| `mart_listing_performance` | One row per listing | Compare listing demand, booked nights, booking amounts, cancellation rates, and property attributes |
| `mart_host_performance` | One row per host | Compare host activity, listing portfolio, booking performance, response rate, and superhost status |

The marts are materialized as tables and are the data sources for the Power BI report.

## Data Quality and Validation

Data quality checks were performed at multiple stages.

### Bronze profiling

The initial profiling covered:

- Null and duplicate primary/business keys.
- Invalid booking statuses.
- Negative booking amounts and fees.
- Invalid or missing booking dates.
- Invalid nights booked.
- Listing and host attribute checks.
- Referential integrity between bookings and listings, and between listings and hosts.

Observed source-level checks included:

- 5,000 bookings with no null or duplicate booking IDs.
- 500 listings with no null or duplicate listing IDs.
- 200 hosts with no null or duplicate host IDs.
- No orphan bookings or orphan listings in the checked relationships.

### dbt tests

Schema tests include checks such as:

- `unique`
- `not_null`
- `accepted_values`
- `relationships`

Singular SQL tests were also used for business-rule and reconciliation checks, including booking status count consistency and host performance totals.

The Gold dimensional models passed the configured dbt tests. The booking performance mart tests also passed. Run the commands below to reproduce the checks in your own environment.

### Reconciliation results

The following totals were reconciled between the OBT, fact table, and analytical marts:

| Metric | Validated total |
|---|---:|
| Bookings | 5,000 |
| Confirmed bookings | 2,503 |
| Cancelled bookings | 2,497 |
| Booking amount | 6,490,520 |
| Cleaning fees | 250,716 |
| Service fees | 150,541 |
| Total booking charges | 6,891,777 |
| Confirmed booking amount | 3,222,998 |
| Total booked nights | 37,427 |

These values describe the supplied dataset and are not live Airbnb metrics.

## Power BI Dashboard

The report contains three pages.

### 1. Executive Overview

Provides a high-level view of booking performance, including:

- Total bookings.
- Confirmed bookings.
- Cancelled bookings.
- Cancellation rate.
- Confirmed booking amount.
- Monthly booking trend.
- Confirmed vs. cancelled bookings by month.
- Monthly cancellation rate.
- Year and month slicers.

### 2. Listing Performance

Analyzes property-level performance, including:

- Total listings.
- Total bookings.
- Confirmed booking amount.
- Total booked nights.
- Listing cancellation rate.
- Booking volume by city.
- Booking amount by property type.
- Top listings by booking count.
- Nightly listing price compared with booking volume.
- City, property type, and room type slicers.

### 3. Host Performance

Analyzes host-level performance, including:

- Total hosts.
- Total listings.
- Total bookings.
- Confirmed booking amount.
- Average host response rate.
- Top hosts by confirmed booking amount.
- Booking comparison by superhost status.
- Response rate compared with confirmed bookings.
- Hosts with high cancellation rates.
- Superhost, host-since, and response-rate slicers.

## Business Definitions and Assumptions

Because the source files did not include complete documentation, the project uses the following working assumptions:

1. `BOOKING_DATE` is treated as the check-in date.
2. `BOOKING_AMOUNT` is treated as accommodation-only amount, excluding cleaning and service fees.
3. `TOTAL_BOOKING_CHARGES` is calculated as `BOOKING_AMOUNT + CLEANING_FEE + SERVICE_FEE`.
4. Cancelled bookings are excluded from confirmed booking amount, but remain included in all-booking counts and all-status booking amount where explicitly labeled.
5. Booking charges are **not** described as realized revenue or cash collected because payment and refund data are not available.
6. Cancellation rate is calculated from the current booking status. Since there is no `CANCELLED_AT` timestamp, monthly cancellation rate is grouped by the booking's assumed check-in month, not the month in which cancellation occurred.
7. Occupancy rate is not calculated because listing availability and available-night data are not provided.
8. `PRICE_PER_NIGHT` is a listing attribute. It is not necessarily the actual nightly price paid for a specific booking.
9. `CREATED_AT` is treated as source-record creation time, not as an update or ingestion timestamp.
10. The currency is not confirmed by source documentation; monetary values are therefore shown without claiming a specific currency.
11. The dataset does not provide enough history to implement a reliable production SCD Type 2 process. Core dimensions are modeled as current-state dimensions (SCD Type 1).

## Repository Structure

A suggested repository layout is:

```text
airbnb-analytics-engineering/
├── README.md
├── airbnb_project_architecture.png
├── models/
│   ├── bronze/
│   ├── silver/
│   │   ├── slv_bookings.sql
│   │   ├── slv_listings.sql
│   │   ├── slv_hosts.sql
│   │   └── schema.yml
│   └── gold/
│       ├── obt_airbnb_bookings.sql
│       ├── fact_bookings.sql
│       ├── dim_date.sql
│       ├── dim_listings.sql
│       ├── dim_hosts.sql
│       ├── mart_booking_performance.sql
│       ├── mart_listing_performance.sql
│       ├── mart_host_performance.sql
│       └── schema.yml
├── tests/
│   ├── assert_booking_status_counts.sql
│   └── assert_host_performance.sql
└── ...
```

Adjust this tree to match the actual folders in your dbt project before publishing.

## Running the dbt Project

After configuring your Snowflake profile locally:

```bash
# Install dependencies (if using the project's dependency setup)
dbt deps

# Check the Snowflake connection
dbt debug

# Build all models and run associated tests
dbt build
```

You can also run selected layers or models:

```bash
dbt run --select bronze
dbt run --select silver
dbt run --select gold
dbt test --select dim_date dim_listings dim_hosts fact_bookings
```

The exact selection syntax depends on the model paths and tags configured in your project. Do not commit credentials or private connection details.

## Future Improvements

- Replace the `CREATED_AT` watermark with a reliable CDC or update-capture design.
- Add ingestion metadata such as batch ID, source filename, and ingestion timestamp.
- Introduce persistent surrogate-key management for dimensions.
- Add payment, refund, cancellation timestamp, and availability-calendar data.
- Add automated orchestration and deployment.
- Add CI checks for dbt compilation, tests, and documentation.
- Add screenshots of the Power BI report to the repository.

## What This Project Demonstrates

- Layered warehouse design (Bronze, Silver, Gold).
- Incremental loading concepts and their limitations.
- Data profiling and referential-integrity validation.
- dbt transformations, Jinja templating, and testing.
- One Big Table and dimensional star-schema modeling.
- Fact and dimension grain definition.
- Business-oriented analytics mart design.
- Reconciliation of analytical outputs.
- Power BI KPI design, visualization, and interactive filtering.

---

**Author:** Youssef Alaraby  
**Project:** Airbnb Analytics Engineering  
**Tools:** Snowflake · dbt · Amazon S3 · SQL · Power BI
# airbnb_project
