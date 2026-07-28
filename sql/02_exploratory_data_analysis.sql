/*******************************************************************************
 * Script Name : 02_exploratory_data_analysis.sql
 * Author      : Jerrie K.
 * Description : Exploratory Data Analysis (EDA) on cleaned tech layoffs data.
 *               Includes aggregations by industry, country, and stage, 
 *               time-series rolling totals, and annual ranking analysis.
 * Target Table: layoffs_staging2
 *******************************************************************************/

-- =============================================================================
-- STEP 1: Baseline Summary & Extreme Values
-- Business Purpose: Identify the peak impact metrics and total scale of layoffs.
-- =============================================================================

-- Peak layoff count and maximum percentage laid off in a single event
SELECT 
    MAX(total_laid_off) AS max_laid_off, 
    MAX(percentage_laid_off) AS max_percentage_laid_off
FROM layoffs_staging2;

-- Companies with 100% layoff (percentage_laid_off = 1) ordered by funds raised
SELECT *
FROM layoffs_staging2
WHERE percentage_laid_off = 1
ORDER BY funds_raised_millions DESC;

-- =============================================================================
-- STEP 2: Categorical Aggregations
-- Business Purpose: Identify which companies, industries, countries, and stages
--                  suffered the heaviest workforce reductions.
-- =============================================================================

-- Total layoffs by company
SELECT
	company,
    SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY company
ORDER BY total_laid_off DESC;

-- Time range covered in the dataset
SELECT 
    MIN(`date`) AS start_date, 
    MAX(`date`) AS end_date
FROM layoffs_staging2;

-- Total layoffs by industry
SELECT 
    industry, 
    SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY industry
ORDER BY total_laid_off DESC;

-- Total layoffs by country
SELECT 
    country, 
    SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY country
ORDER BY total_laid_off DESC;

-- Total layoffs by year
SELECT 
    YEAR(`date`) AS `year`, 
    SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
WHERE `date` IS NOT NULL
GROUP BY YEAR(`date`)
ORDER BY `year` DESC;

-- Total layoffs by company stage (e.g., Post-IPO, Series B)
SELECT 
    stage, 
    SUM(total_laid_off) AS total_laid_off
FROM layoffs_staging2
GROUP BY stage
ORDER BY total_laid_off DESC;

-- =============================================================================
-- STEP 3: Time-Series & Monthly Rolling Total Analysis
-- Business Purpose: Track monthly layoff trends and cumulative acceleration over time.
-- =============================================================================

-- Monthly aggregated layoffs
SELECT 
    DATE_FORMAT(`date`, '%Y-%m') AS `month`, 
    SUM(total_laid_off) AS total_off
FROM layoffs_staging2
WHERE `date` IS NOT NULL
GROUP BY `month`
ORDER BY `month` ASC;

-- Calculate cumulative rolling total per month using CTE and Window Function
WITH Monthly_Layoffs AS (
    SELECT 
        DATE_FORMAT(`date`, '%Y-%m') AS `month`, 
        SUM(total_laid_off) AS total_off
    FROM layoffs_staging2
    WHERE `date` IS NOT NULL
    GROUP BY `month`
)
SELECT 
    `month`, 
    total_off,
    SUM(total_off) OVER (ORDER BY `month`) AS rolling_total
FROM Monthly_Layoffs
ORDER BY `month` ASC;

-- =============================================================================
-- STEP 4: Advanced Multi-Level Ranking (Top 5 Companies per Year)
-- Business Purpose: Highlight the most impacted enterprises per year to understand 
--                  how layoff dynamics shifted across economic cycles.
-- =============================================================================

WITH Company_Year AS (
    SELECT 
        company, 
        YEAR(`date`) AS `year`, 
        SUM(total_laid_off) AS total_laid_off
    FROM layoffs_staging2
    WHERE `date` IS NOT NULL
    GROUP BY company, YEAR(`date`)
), 
Company_Year_Rank AS (
    SELECT 
        company,
        `year`,
        total_laid_off,
        DENSE_RANK() OVER (PARTITION BY `year` ORDER BY total_laid_off DESC) AS ranking
    FROM Company_Year
)
SELECT 
    company,
    `year`,
    total_laid_off,
    ranking
FROM Company_Year_Rank
WHERE ranking <= 5
ORDER BY `year` ASC, ranking ASC;

