-- ============================================================
--  LABOUR MARKET DATA – CLEANING & PREPARATION
--  SQL Server version | Database: European Employment/Unemployment Rates
--  Source tables: dbo.Employment  |  dbo.Unemployment
--  Year columns are named: 2015, 2016 ... 2024 (quoted with brackets)
--  Run each step in order. Each step depends on the previous.
-- ============================================================


-- ============================================================
-- STEP 1 – COUNTRY NAME LOOKUP TABLE
-- ============================================================

DROP TABLE IF EXISTS dbo.country_lookup;

CREATE TABLE dbo.country_lookup (
    iso          CHAR(2)     NOT NULL PRIMARY KEY,
    country_name VARCHAR(60) NOT NULL,
    region       VARCHAR(30) NOT NULL
);

INSERT INTO dbo.country_lookup (iso, country_name, region) VALUES
    ('AT', 'Austria',              'Western Europe'),
    ('BA', 'Bosnia & Herzegovina', 'South-East Europe'),
    ('BE', 'Belgium',              'Western Europe'),
    ('BG', 'Bulgaria',             'Eastern Europe'),
    ('CH', 'Switzerland',          'Western Europe'),
    ('CY', 'Cyprus',               'Southern Europe'),
    ('CZ', 'Czechia',              'Eastern Europe'),
    ('DE', 'Germany',              'Western Europe'),
    ('DK', 'Denmark',              'Northern Europe'),
    ('EE', 'Estonia',              'Northern Europe'),
    ('ES', 'Spain',                'Southern Europe'),
    ('FI', 'Finland',              'Northern Europe'),
    ('FR', 'France',               'Western Europe'),
    ('GR', 'Greece',               'Southern Europe'),
    ('HR', 'Croatia',              'South-East Europe'),
    ('HU', 'Hungary',              'Eastern Europe'),
    ('IE', 'Ireland',              'Western Europe'),
    ('IS', 'Iceland',              'Northern Europe'),
    ('IT', 'Italy',                'Southern Europe'),
    ('LT', 'Lithuania',            'Northern Europe'),
    ('LU', 'Luxembourg',           'Western Europe'),
    ('LV', 'Latvia',               'Northern Europe'),
    ('ME', 'Montenegro',           'South-East Europe'),
    ('MK', 'North Macedonia',      'South-East Europe'),
    ('MT', 'Malta',                'Southern Europe'),
    ('NL', 'Netherlands',          'Western Europe'),
    ('NO', 'Norway',               'Northern Europe'),
    ('PL', 'Poland',               'Eastern Europe'),
    ('PT', 'Portugal',             'Southern Europe'),
    ('RO', 'Romania',              'Eastern Europe'),
    ('RS', 'Serbia',               'South-East Europe'),
    ('SE', 'Sweden',               'Northern Europe'),
    ('SI', 'Slovenia',             'South-East Europe'),
    ('SK', 'Slovakia',             'Eastern Europe'),
    ('TR', 'Turkey',               'South-East Europe');


-- ============================================================
-- STEP 2 – UNPIVOT EMPLOYMENT: wide → long format
-- Turns 10 year columns into (year, employment_rate) rows.
-- NULL years are excluded automatically by each WHERE clause.
-- ============================================================
IF OBJECT_ID('dbo.employment_long', 'U') IS NOT NULL
    DROP TABLE dbo.employment_long;

SELECT sex, age, iso, 2015 AS year, [2015] AS employment_rate
INTO dbo.employment_long
FROM dbo.Employment WHERE [2015] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2016, [2016] FROM dbo.Employment WHERE [2016] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2017, [2017] FROM dbo.Employment WHERE [2017] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2018, [2018] FROM dbo.Employment WHERE [2018] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2019, [2019] FROM dbo.Employment WHERE [2019] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2020, [2020] FROM dbo.Employment WHERE [2020] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2021, [2021] FROM dbo.Employment WHERE [2021] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2022, [2022] FROM dbo.Employment WHERE [2022] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2023, [2023] FROM dbo.Employment WHERE [2023] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2024, [2024] FROM dbo.Employment WHERE [2024] IS NOT NULL;


-- ============================================================
-- STEP 3 – UNPIVOT UNEMPLOYMENT: wide → long format
-- ============================================================
IF OBJECT_ID('dbo.unemployment_long',  'U') IS NOT NULL 
DROP TABLE dbo.unemployment_long;

SELECT sex, age, iso, 2015 AS year, [2015] AS unemployment_rate
INTO dbo.unemployment_long
FROM dbo.Unemployment WHERE [2015] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2016, [2016] FROM dbo.Unemployment WHERE [2016] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2017, [2017] FROM dbo.Unemployment WHERE [2017] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2018, [2018] FROM dbo.Unemployment WHERE [2018] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2019, [2019] FROM dbo.Unemployment WHERE [2019] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2020, [2020] FROM dbo.Unemployment WHERE [2020] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2021, [2021] FROM dbo.Unemployment WHERE [2021] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2022, [2022] FROM dbo.Unemployment WHERE [2022] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2023, [2023] FROM dbo.Unemployment WHERE [2023] IS NOT NULL
UNION ALL
SELECT sex, age, iso, 2024, [2024] FROM dbo.Unemployment WHERE [2024] IS NOT NULL;


GO 
-- ============================================================
-- STEP 4 – VALIDATION CHECKS
-- Run these before Step 5 to make sure the data looks right.
-- ============================================================

-- 4a. Row counts
--     Employment:   420 rows × 10 years → expect ~3,900 rows (some NULLs dropped)
--     Unemployment: 2450 rows × 10 years → expect ~21,000 rows (more NULLs)
SELECT 'employment_long'   AS tbl, COUNT(*) AS row_count FROM dbo.employment_long
UNION ALL
SELECT 'unemployment_long' AS tbl, COUNT(*) AS row_count FROM dbo.unemployment_long;

-- 4b. Any rates outside valid 0–100 range?
SELECT 'employment'   AS src, COUNT(*) AS out_of_range
FROM dbo.employment_long   WHERE employment_rate   < 0 OR employment_rate   > 100
UNION ALL
SELECT 'unemployment' AS src, COUNT(*) AS out_of_range
FROM dbo.unemployment_long WHERE unemployment_rate < 0 OR unemployment_rate > 100;

-- 4c. SEX column should only contain 'M' and 'F'
SELECT DISTINCT sex FROM dbo.employment_long
UNION
SELECT DISTINCT sex FROM dbo.unemployment_long;

-- 4d. Any ISO codes missing from the country lookup?
SELECT DISTINCT e.iso
FROM dbo.employment_long e
LEFT JOIN dbo.country_lookup c ON e.iso = c.iso
WHERE c.iso IS NULL;

-- 4e. Data completeness per year in employment
SELECT year,
       COUNT(*)                                              AS total_rows,
       COUNT(employment_rate)                               AS non_null_rows,
       ROUND(COUNT(employment_rate) * 100.0 / COUNT(*), 1) AS pct_complete
FROM dbo.employment_long
GROUP BY year
ORDER BY year;

GO 

-- ============================================================
-- STEP 5 – MASTER ANALYSIS TABLE
-- Joins both long tables on the 6 shared age bands,
-- adds country names, regions, and helper columns for analysis.
--
-- Shared age bands: 15-24 | 15-29 | 15-64 | 20-64 | 25-54 | 55-64
-- ============================================================

IF OBJECT_ID('dbo.unemployment_long',  'U') IS NOT NULL 
DROP TABLE dbo.unemployment_long;

SELECT
    e.year,
    e.iso,
    cl.country_name,
    cl.region,
    e.sex,
    e.age,
    e.employment_rate,
    u.unemployment_rate,

    -- Period label for easy trend grouping
    CASE
        WHEN e.year BETWEEN 2015 AND 2019 THEN 'pre-COVID'
        WHEN e.year = 2020               THEN 'COVID'
        WHEN e.year BETWEEN 2021 AND 2024 THEN 'recovery'
    END AS period,

    -- Flag for COVID year filtering
    CASE WHEN e.year = 2020 THEN 1 ELSE 0 END AS is_covid_year

INTO dbo.labour_market

FROM dbo.employment_long e
JOIN dbo.unemployment_long u
    ON  e.sex  = u.sex
    AND e.age  = u.age
    AND e.iso  = u.iso
    AND e.year = u.year
JOIN dbo.country_lookup cl
    ON  e.iso  = cl.iso

-- Only keep the 6 age bands that exist in both tables
WHERE e.age IN ('15-24', '15-29', '15-64', '20-64', '25-54', '55-64');


-- ============================================================
-- FINAL CHECK – preview the master table
-- ============================================================

SELECT TOP 20 *
FROM dbo.labour_market
ORDER BY year, iso, sex, age;