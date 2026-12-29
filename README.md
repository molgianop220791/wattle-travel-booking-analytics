# Wattle Travel Group: Network Booking Analytics

A SQL Server reporting layer for a fictional travel agency. It finds errors that a clean total hides, then answers nine executive questions with figures that reconcile.

**Tools:** SQL Server 2022, T-SQL, SSMS, Git

## Business problem

The agency receives flight schedules from one supplier and bookings from another system. Both feeds pass every structural check: keys are unique and no foreign key is broken. The values are still wrong in ways that affect decisions. The source cannot be edited, so every correction happens in views.

## Key findings (August 2025)

| Finding | Evidence | Why it matters |
|---|---|---|
| Duplicates inflate booking value | 5 duplicate bookings worth A$36,600, or 10.38% of gross value | The top customer on gross value falls from rank 1 to rank 11 on net value |
| A small total variance hides wrong rows | Total flight hours are only 2.02% out, but 13 of 16 flights are wrong | Departure and arrival are local times in different time zones |
| Most schedule records cannot be trusted | After correction, 4 of 16 flights are plausible and 3 arrive before they depart | The supplier feed has a second defect to raise |
| Conversion depends on the denominator | 62.5% of the full schedule, 100% of the dates covered by ticketing data | The ticketing extract stops on 10 August, so this is missing data, not weak sales |
| Route yield analysis is not supported | Correlation between booking value and distance is -0.22 | The recommendation is not to build the model |

Answers to all nine questions are in [docs/findings.md](docs/findings.md).

## Data model

```mermaid
flowchart LR
    SRC[(Source tables<br/>dbo)] --> STG[Staging views<br/>stg]
    REF[(Reference tables<br/>ref)] --> STG
    STG --> RPT[Star schema<br/>rpt]
    RPT --> DQ[22 checks<br/>dq]
    RPT --> ANS[Executive questions]
```

| Layer | Contents |
|---|---|
| `ref` | Mappings for stations, carriers, route distances and frequent flyer tiers |
| `stg` | 5 views, one per source table. Adds UTC times, block hours and a duplicate sequence |
| `rpt` | 7 views (5 dimensions, 2 fact views) and a date table for the Australian financial year |
| `dq` | 1 view that compares 22 results with known control values |

Design choices:

- **Duplicates are flagged, not deleted.** Gross and net values come from the same rows.
- **Flight is a dimension.** The business event is a booking, and flights without tickets stay visible.
- **Station plays two roles.** It joins once as origin and once as destination.

The rules behind the views are in [docs/business-rules.md](docs/business-rules.md).

## Repository structure

```text
wattle-travel-booking-analytics/
├── README.md
├── docs/
│   ├── business-rules.md
│   ├── data-setup.md
│   └── findings.md
└── sql/
    ├── 00_source_data.sql
    ├── 01_schemas_and_reference_tables.sql
    ├── 02_profiling.sql
    ├── 03_staging_views.sql
    ├── 04_reporting_views.sql
    ├── 05_validation.sql
    ├── 06_executive_questions.sql
    └── 07_scenario_analysis.sql
```

## Run the project

1. Create an empty database in SQL Server.
2. Run the scripts in `sql/` in number order, starting with `00_source_data.sql`.
3. Check that `05_validation.sql` returns `READY` before using any result.

The data is included, so every result can be reproduced. Tables and columns are described in [docs/data-setup.md](docs/data-setup.md).

## Limitations

- The dataset is small: 54 tickets, 25 customers and 16 flights over 16 days. Findings show method, not market trends.
- UTC offsets are fixed for August 2025. A longer period needs offsets by date because of daylight saving.
- There is no cost, margin, cabin or capacity data, so profitability cannot be assessed.

## About

Portfolio project by [Muhammad Olgiano Paellorisky](https://github.com/molgianop220791), based on a training case study. SQL was developed with AI assistance and checked against the source tables. Wattle Travel Group is fictional and all data is synthetic. The dataset is shared with the training provider's permission. Course guides are not included.
