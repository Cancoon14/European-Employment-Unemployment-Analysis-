-- ============================================================
--  LABOUR MARKET ANALYSIS QUERIES
--  SQL Server | Source table: dbo.labour_market
--  Portfolio-ready queries demonstrating:
--  CTEs, window functions, CASE WHEN, aggregation, ranking
-- ============================================================
 
 
-- ============================================================
-- QUERY 1 – GENDER EMPLOYMENT GAP OVER TIME- Questions Answered
-- For each country and year, how large is the gap between
-- male and female employment rates (age band 25-54, prime
-- working age)? Track whether the gap is closing or widening.
-- Techniques: PIVOT via self-join, window function (LAG),
--             derived column, CTE
-- ============================================================
 
WITH gender_gap AS (
    SELECT
        year,
        iso,
        country_name,
        region,
        MAX(CASE WHEN sex = 'M' THEN employment_rate END) AS male_rate,
        MAX(CASE WHEN sex = 'F' THEN employment_rate END) AS female_rate
    FROM dbo.labour_market
    WHERE age = '25-54'
    GROUP BY year, iso, country_name, region
),
gap_with_trend AS (
    SELECT
        year,
        iso,
        country_name,
        region,
        male_rate,
        female_rate,
        ROUND(male_rate - female_rate, 1)                        AS gender_gap,
        LAG(ROUND(male_rate - female_rate, 1)) OVER (
            PARTITION BY iso ORDER BY year)                      AS prev_year_gap,
        ROUND(
            (male_rate - female_rate)
            - LAG(male_rate - female_rate) OVER (
                PARTITION BY iso ORDER BY year)
        , 1)                                                     AS gap_change_yoy
    FROM gender_gap
)
SELECT
    year,
    iso,
    country_name,
    region,
    male_rate,
    female_rate,
    gender_gap,
    prev_year_gap,
    gap_change_yoy,
    CASE
        WHEN gap_change_yoy < 0 THEN 'Closing'
        WHEN gap_change_yoy > 0 THEN 'Widening'
        WHEN gap_change_yoy = 0 THEN 'Stable'
        ELSE 'N/A (first year)'
    END AS gap_trend
FROM gap_with_trend
ORDER BY year, gender_gap DESC;
 
 
-- ============================================================
-- QUERY 1b – SUMMARY: BIGGEST AND SMALLEST GAPS IN 2024
-- Good for a dashboard headline stat or chart annotation
-- ============================================================
 
WITH gender_gap AS (
    SELECT
        year,
        iso,
        country_name,
        region,
        MAX(CASE WHEN sex = 'M' THEN employment_rate END) AS male_rate,
        MAX(CASE WHEN sex = 'F' THEN employment_rate END) AS female_rate
    FROM dbo.labour_market
    WHERE age = '25-54'
    GROUP BY year, iso, country_name, region
)
SELECT TOP 10
    country_name,
    region,
    male_rate,
    female_rate,
    ROUND(male_rate - female_rate, 1) AS gender_gap,
    RANK() OVER (ORDER BY male_rate - female_rate DESC) AS gap_rank
FROM gender_gap
WHERE year = 2024
ORDER BY gender_gap DESC;
-- ============================================================
-- QUERY 2 – COVID IMPACT: EMPLOYMENT DROP 2019 → 2020
-- Which countries suffered the biggest employment shock?
-- Which held steady? Ranked by severity of drop.
-- Techniques: self-join on year, RANK(), CASE WHEN
-- ============================================================
 
WITH pre_covid AS (
    SELECT iso, country_name, region, sex, age, employment_rate AS rate_2019
    FROM dbo.labour_market
    WHERE year = 2019 AND age = '15-64'
),
covid_year AS (
    SELECT iso, sex, age, employment_rate AS rate_2020
    FROM dbo.labour_market
    WHERE year = 2020 AND age = '15-64'
)
SELECT
    p.iso,
    p.country_name,
    p.region,
    p.sex,
    p.rate_2019,
    c.rate_2020,
    ROUND(c.rate_2020 - p.rate_2019, 1)                  AS absolute_change,
    ROUND((c.rate_2020 - p.rate_2019) / p.rate_2019 * 100, 1) AS pct_change,
    RANK() OVER (
        PARTITION BY p.sex
        ORDER BY c.rate_2020 - p.rate_2019 ASC)          AS hardest_hit_rank,
    CASE
        WHEN c.rate_2020 - p.rate_2019 <= -3  THEN 'Severe drop (>3pp)'
        WHEN c.rate_2020 - p.rate_2019 <= -1  THEN 'Moderate drop (1-3pp)'
        WHEN c.rate_2020 - p.rate_2019 <   0  THEN 'Minor drop (<1pp)'
        WHEN c.rate_2020 - p.rate_2019 =   0  THEN 'No change'
        ELSE                                       'Increased'
    END AS impact_category
FROM pre_covid p
JOIN covid_year c
    ON  p.iso = c.iso
    AND p.sex = c.sex
    AND p.age = c.age
ORDER BY absolute_change ASC;

-- ============================================================
-- QUERY 3 – RECOVERY SPEED: HOW FAST DID COUNTRIES BOUNCE BACK?
-- Compares 2024 employment rate vs 2019 (pre-COVID baseline)
-- to see who fully recovered, who surpassed, who is still behind.
-- Techniques: CTE, CASE WHEN tiering, window RANK()
-- ============================================================
 
WITH baseline AS (
    SELECT iso, country_name, region, sex, age,
           employment_rate AS rate_2019
    FROM dbo.labour_market
    WHERE year = 2019 AND age = '15-64'
),
latest AS (
    SELECT iso, sex, age,
           employment_rate AS rate_2024
    FROM dbo.labour_market
    WHERE year = 2024 AND age = '15-64'
)
SELECT
    b.iso,
    b.country_name,
    b.region,
    b.sex,
    b.rate_2019,
    l.rate_2024,
    ROUND(l.rate_2024 - b.rate_2019, 1)  AS recovery_delta,
    RANK() OVER (
        PARTITION BY b.sex
        ORDER BY l.rate_2024 - b.rate_2019 DESC) AS recovery_rank,
    CASE
        WHEN l.rate_2024 - b.rate_2019 >= 2  THEN 'Exceeded baseline'
        WHEN l.rate_2024 - b.rate_2019 >= 0  THEN 'Fully recovered'
        WHEN l.rate_2024 - b.rate_2019 >= -2 THEN 'Nearly recovered'
        ELSE                                      'Still below baseline'
    END AS recovery_status
FROM baseline b
JOIN latest l
    ON  b.iso = l.iso
    AND b.sex = l.sex
    AND b.age = l.age
ORDER BY recovery_delta DESC;

-- ============================================================
-- QUERY 4 – YOUTH vs SENIOR UNEMPLOYMENT
-- Compares unemployment rate for 15-24 (youth) vs 55-64
-- (seniors) side by side. Youth unemployment is typically
-- 2-4x higher — this query shows where that ratio is worst.
-- Techniques: conditional aggregation, ratio calculation,
--             NTILE() for quartile banding
-- ============================================================
 
WITH age_comparison AS (
    SELECT
        year,
        iso,
        country_name,
        region,
        sex,
        MAX(CASE WHEN age = '15-24' THEN unemployment_rate END) AS youth_unemp,
        MAX(CASE WHEN age = '55-64' THEN unemployment_rate END) AS senior_unemp
    FROM dbo.labour_market
    WHERE age IN ('15-24', '55-64')
    GROUP BY year, iso, country_name, region, sex
),
with_ratio AS (
    SELECT *,
        ROUND(youth_unemp / NULLIF(senior_unemp, 0), 1) AS youth_to_senior_ratio
    FROM age_comparison
    WHERE youth_unemp IS NOT NULL AND senior_unemp IS NOT NULL
)
SELECT
    year,
    iso,
    country_name,
    region,
    sex,
    youth_unemp,
    senior_unemp,
    youth_to_senior_ratio,
    NTILE(4) OVER (
        PARTITION BY year, sex
        ORDER BY youth_to_senior_ratio DESC) AS ratio_quartile,
    CASE
        WHEN youth_to_senior_ratio >= 4 THEN 'Extreme youth penalty (4x+)'
        WHEN youth_to_senior_ratio >= 2 THEN 'High youth penalty (2-4x)'
        WHEN youth_to_senior_ratio >= 1 THEN 'Moderate (1-2x)'
        ELSE                                 'Youth below senior rate'
    END AS penalty_band
FROM with_ratio
ORDER BY year, youth_to_senior_ratio DESC;
 
 
-- ============================================================
-- QUERY 4b – YOUTH UNEMPLOYMENT RANKING IN 2024
-- Clean single-year snapshot good for a bar chart
-- ============================================================
 
SELECT
    iso,
    country_name,
    region,
    sex,
    youth_unemp,
    senior_unemp,
    youth_to_senior_ratio,
    RANK() OVER (PARTITION BY sex ORDER BY youth_unemp DESC) AS youth_unemp_rank
FROM (
    SELECT
        iso,
        country_name,
        region,
        sex,
        MAX(CASE WHEN age = '15-24' THEN unemployment_rate END) AS youth_unemp,
        MAX(CASE WHEN age = '55-64' THEN unemployment_rate END) AS senior_unemp,
        ROUND(
            MAX(CASE WHEN age = '15-24' THEN unemployment_rate END)
            / NULLIF(MAX(CASE WHEN age = '55-64' THEN unemployment_rate END), 0)
        , 1) AS youth_to_senior_ratio
    FROM dbo.labour_market
    WHERE year = 2024 AND age IN ('15-24', '55-64')
    GROUP BY iso, country_name, region, sex
) ranked
ORDER BY sex, youth_unemp_rank;

-- ============================================================
-- QUERY 5 – COUNTRY TIER RANKING (OVERALL LABOUR MARKET HEALTH)
-- Ranks every country using a composite score across three
-- metrics: employment rate, unemployment rate, gender gap.
-- Good capstone query to tie the whole project together.
-- Techniques: multiple CTEs, RANK(), NTILE(), scoring logic
-- ============================================================
 
WITH metrics AS (
    SELECT
        iso,
        country_name,
        region,
        -- Average employment rate across both sexes, prime age, 2024
        AVG(CASE WHEN age = '25-54' AND year = 2024
                 THEN employment_rate END)                       AS avg_employment,
        -- Average unemployment rate across both sexes, broad age, 2024
        AVG(CASE WHEN age = '15-64' AND year = 2024
                 THEN unemployment_rate END)                     AS avg_unemployment,
        -- Gender gap in prime age employment 2024
        MAX(CASE WHEN age = '25-54' AND sex = 'M' AND year = 2024
                 THEN employment_rate END)
        - MAX(CASE WHEN age = '25-54' AND sex = 'F' AND year = 2024
                 THEN employment_rate END)                       AS gender_gap_2024
    FROM dbo.labour_market
    GROUP BY iso, country_name, region
),
ranked AS (
    SELECT *,
        RANK() OVER (ORDER BY avg_employment   DESC) AS emp_rank,
        RANK() OVER (ORDER BY avg_unemployment ASC)  AS unemp_rank,
        RANK() OVER (ORDER BY gender_gap_2024  ASC)  AS gap_rank
    FROM metrics
    WHERE avg_employment IS NOT NULL
      AND avg_unemployment IS NOT NULL
      AND gender_gap_2024 IS NOT NULL
),
scored AS (
    SELECT *,
        ROUND((emp_rank + unemp_rank + gap_rank) / 3.0, 1) AS composite_score
    FROM ranked
)
SELECT
    iso,
    country_name,
    region,
    ROUND(avg_employment,   1) AS avg_employment,
    ROUND(avg_unemployment, 1) AS avg_unemployment,
    ROUND(gender_gap_2024,  1) AS gender_gap,
    emp_rank,
    unemp_rank,
    gap_rank,
    composite_score,
    RANK() OVER (ORDER BY composite_score ASC) AS overall_rank,
    NTILE(4) OVER (ORDER BY composite_score ASC) AS tier
FROM scored
ORDER BY overall_rank;