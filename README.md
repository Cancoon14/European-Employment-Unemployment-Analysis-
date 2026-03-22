# European Labour Market Analysis (2015–2024)

A SQL-based data analysis project exploring employment and unemployment trends across 35 European countries over a 10-year period. Built as part of a data analyst portfolio to demonstrate data cleaning, transformation, and analytical thinking using SQL Server.

---

## Project Overview

This project investigates key labour market questions using real European employment and unemployment data:

- How large is the gender employment gap across Europe, and is it closing?
- Which countries were hit hardest by the COVID-19 shock in 2020?
- How fast did different countries recover to pre-COVID employment levels?
- Where is the gap between youth and senior unemployment most extreme?
- Which countries rank highest on overall labour market health in 2024?

---

## Dataset

| File | Rows | Description |
|---|---|---|
| `Employment.xlsx` | 420 | Employment rates by country, sex, and age band |
| `Unemployment.xlsx` | 2,450 | Unemployment rates by country, sex, and age band |

**Coverage:** 35 European countries including EU members, Switzerland, Norway, Iceland, Turkey, and the Western Balkans

**Period:** 2015 – 2024 (10 years)

**Dimensions:** Sex (M/F), 6 shared age bands (15-24, 15-29, 15-64, 20-64, 25-54, 55-64)

**Source:** European labour market statistics (Eurostat / OECD)

> Note: The unemployment dataset contains a higher degree of missing values (~15–20% per year), particularly for narrow age bands in smaller countries. Missing values were handled during the cleaning phase rather than imputed.

---

## Tools

- **SQL Server** (Microsoft SQL Server 17.0, SSMS)
- **Excel** — raw data source

---

## Repository Structure

```
├── data/
│   ├── Employment.xlsx
│   └── Unemployment.xlsx
├── sql/
│   ├── 01_data_cleaning.sql       -- staging, UNPIVOT, lookup table, master table
│   └── 02_analysis_queries.sql    -- all 5 analysis queries
└── README.md
```

---

## SQL Techniques Used

| Technique | Where used |
|---|---|
| `SELECT ... INTO` | Creating transformed tables from raw data |
| `UNION ALL` | UNPIVOT wide → long format (10 year columns → rows) |
| Common Table Expressions (CTEs) | All analysis queries — multi-step logic |
| Chained CTEs | Query 1 — building gender gap then trend in two steps |
| `CASE WHEN` | Conditional aggregation, period labelling, impact tiers |
| `LAG()` window function | Year-over-year gap change in Query 1 |
| `RANK()` window function | Country rankings in Queries 2, 3, 4 |
| `NTILE()` window function | Quartile banding in Query 4 |
| `NULLIF()` | Division-by-zero guard in youth/senior ratio |
| Self-join on year | Comparing 2019 vs 2020 and 2019 vs 2024 |
| Lookup table join | Adding country names and regions |

---

## Data Cleaning Steps

The raw Excel files required several transformations before analysis:

**1. Country lookup table** — created manually to map ISO-2 codes (e.g. `AT`) to readable country names and regions (e.g. `Austria`, `Western Europe`)

**2. UNPIVOT (wide → long format)** — the raw data had one column per year (`2015`, `2016` ... `2024`). This was transformed into a single `year` column using `UNION ALL`, making all time-based queries significantly simpler

**3. NULL handling** — missing values were excluded at the UNPIVOT stage using `WHERE [year] IS NOT NULL`, preserving data integrity without imputation

**4. Master table** — both long-format tables were joined on the 6 shared age bands, enriched with country names and regions, and two helper columns were added: `period` (pre-COVID / COVID / recovery) and `is_covid_year`

---

## Key Findings

### Gender Employment Gap
- **Turkey** has the largest gender gap in Europe at **40.7 percentage points** in 2024 (male 84.5% vs female 43.8%), and the gap has *widened* over the decade
- **Bosnia & Herzegovina** and **Italy** follow at ~29pp and ~19pp respectively
- **Northern European countries** (Norway, Sweden, Finland) consistently show the smallest gaps, around 3–6pp
- The gap is closing in most Western European countries but widening in parts of South-East Europe

### COVID-19 Impact (2019 → 2020)
- Southern European countries with tourism-heavy economies (Greece, Spain, Portugal) saw the steepest employment drops
- Northern and Eastern European countries showed greater resilience, with some recording near-zero change
- The impact was uneven by sex — female employment in certain countries dropped more sharply than male

### Recovery (2019 → 2024 baseline)
- The majority of countries fully recovered to pre-COVID employment levels by 2024
- Several Northern European countries **exceeded** their 2019 baseline, suggesting the labour market tightened post-pandemic
- A small number of countries, particularly in South-East Europe, remain below their 2019 levels

### Youth vs Senior Unemployment
- Youth unemployment (15-24) is consistently 2–4x higher than senior unemployment (55-64) across Europe
- The ratio is most extreme in **Greece** and **Spain**, where youth unemployment remains structurally high even in recovery years
- **Switzerland**, **Germany**, and **the Netherlands** show the smallest youth penalty, with ratios close to 1.5x

---

## How to Run

1. Create a database in SQL Server (e.g. `European Employment/Unemployment Rates`)
2. Import `Employment.xlsx` and `Unemployment.xlsx` as tables `dbo.Employment` and `dbo.Unemployment` using the SSMS Import Wizard
3. Run `01_data_cleaning.sql` top to bottom — this creates all intermediate and master tables
4. Run queries from `02_analysis_queries.sql` individually by highlighting each block and pressing `F5`

---

## About

Built by [Alexandru Arbanas] as part of a data analyst portfolio.  
Focused on demonstrating practical SQL skills on a real-world dataset with a clear analytical narrative.

[LinkedIn](https://www.linkedin.com/in/arbanas-alexandru-81070b224/) · [Portfolio](https://github.com/Cancoon14?tab=repositories)
