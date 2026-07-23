/*******************************************************************************
 * Script Name : 01_data_cleaning.sql
 * Author      : Jerrie K.
 * Description : End-to-end data cleaning pipeline for global tech layoffs data.
 *               Handles deduplication, string standardization, date type 
 *               casting, and missing value imputation via self-joins.
 * Target Table: layoffs_staging2
 * Source Data : layoffs (Raw Import)
 *******************************************************************************/

-- =============================================================================
-- STEP 1: Staging Environment Setup
-- Business Purpose: Isolate raw data from transformation layers to ensure 
--                  reproducibility and prevent permanent raw data loss.
-- =============================================================================

DROP TABLE IF EXISTS layoffs_staging;

CREATE TABLE layoffs_staging LIKE layoffs;

INSERT INTO layoffs_staging
SELECT * FROM layoffs;

-- =============================================================================
-- STEP 2: Deduplication via Window Function
-- Business Purpose: Duplicate entries skew total employee layoff metrics.
-- Technical Note  : MySQL does not support direct DELETE on non-updatable CTEs.
--                  Therefore, we materialize row numbers into a staging table.
-- =============================================================================

-- Find out duplicates
SELECT *,
ROW_NUMBER() OVER(
PARTITION BY company,
			location,
			industry,
            total_laid_off,
            percentage_laid_off,
            `date`,
            stage,
            country,
            funds_raised_millions) AS row_num
FROM layoffs_staging;

-- Make it as a CTE
WITH duplicate_cte AS
(
SELECT *,
ROW_NUMBER() OVER(
PARTITION BY company,
			location,
			industry,
            total_laid_off,
            percentage_laid_off,
            `date`,
            stage,
            country,
            funds_raised_millions) AS row_num
FROM layoffs_staging
)
SELECT *
FROM duplicate_cte
WHERE row_num > 1;

-- Confirm there're real duplicates
SELECT *
FROM layoffs_staging
WHERE company = 'Oda';

-- Try removing duplicates (This query won't work)
WITH duplicate_cte AS
(
SELECT *,
ROW_NUMBER() OVER(
PARTITION BY company,
			location,
			industry,
            total_laid_off,
            percentage_laid_off,
            `date`,
            stage,
            country,
            funds_raised_millions) AS row_num
FROM layoffs_staging
)
DELETE
FROM duplicate_cte
WHERE row_num > 1;


CREATE TABLE `layoffs_staging2` (
  `company` text,
  `location` text,
  `industry` text,
  `total_laid_off` int DEFAULT NULL,
  `percentage_laid_off` text,
  `date` text,
  `stage` text,
  `country` text,
  `funds_raised_millions` int DEFAULT NULL,
  `row_num` INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT INTO layoffs_staging2
SELECT *,
ROW_NUMBER() OVER(
PARTITION BY company,
			location,
			industry,
            total_laid_off,
            percentage_laid_off,
            `date`,
            stage,
            country,
            funds_raised_millions) AS row_num
FROM layoffs_staging;

-- Remove duplicates
DELETE
FROM layoffs_staging2
WHERE row_num > 1;

-- Confirm that duplicates are removed properly.
SELECT *
FROM layoffs_staging2
WHERE row_num > 1;



-- Standardizing data

SELECT company, TRIM(company)
FROM layoffs_staging2;

UPDATE layoffs_staging2
SET company = TRIM(company);

SELECT DISTINCT industry
FROM layoffs_staging2
WHERE industry LIKE 'Crypto%';

UPDATE layoffs_staging2
SET industry = 'Crypto'
WHERE industry LIKE 'Crypto%';

-- Confirm
SELECT DISTINCT industry
FROM layoffs_staging2;

SELECT DISTINCT country
FROM layoffs_staging2
ORDER BY 1;
-- Found US and US.

SELECT DISTINCT country, TRIM(TRAILING '.' FROM country)
FROM layoffs_staging2
ORDER BY 1;

UPDATE layoffs_staging2
SET country = TRIM(TRAILING '.' FROM country)
WHERE country LIKE 'United States%';

-- Confirm
SELECT DISTINCT country
FROM layoffs_staging2
ORDER BY 1;

-- Standardize date
SELECT `date`
FROM layoffs_staging2;

SELECT `date`,
STR_TO_DATE(`date`, '%m/%d/%Y')
FROM layoffs_staging2;

UPDATE layoffs_staging2
SET `date` = STR_TO_DATE(`date`, '%m/%d/%Y');

-- Confirm
SELECT `date`
FROM layoffs_staging2;


-- Modify the data type
ALTER TABLE layoffs_staging2
MODIFY COLUMN `date` DATE;


-- Explore null or missing data
SELECT *
FROM layoffs_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;

UPDATE layoffs_staging2
SET industry = NULL
WHERE industry = '';

SELECT *
FROM layoffs_staging2
WHERE industry IS NULL
OR industry = '';

SELECT *
FROM layoffs_staging2
WHERE company = 'Airbnb';

SELECT *
FROM layoffs_staging2 t1
JOIN layoffs_staging2 t2
  ON t1.company = t2.company
WHERE (t1.industry IS NULL OR t1.industry = '')
AND t2.industry IS NOT NULL;

UPDATE layoffs_staging2 t1
JOIN layoffs_staging2 t2
  ON t1.company = t2.company
SET t1.industry = t2.industry
WHERE (t1.industry IS NULL OR t1.industry = '')
AND t2.industry IS NOT NULL;


SELECT *
FROM layoffs_staging2
WHERE company LIKE 'Bally%';

SELECT *
FROM layoffs_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;
-- Should we trust these data?

ALTER TABLE layoffs_staging2
DROP COLUMN row_num;

