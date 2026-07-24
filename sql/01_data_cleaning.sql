/*******************************************************************************
 * Script Name : 01_data_cleaning.sql
 * Author      : Hyeri K.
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
--                  Thus, we materialize row numbers into a staging table.
-- =============================================================================

-- Drop staging table 2 if it already exists to allow safe reruns
DROP TABLE IF EXISTS layoffs_staging2;

-------- Create production staging table schema with row_num attribute
CREATE TABLE `layoffs_staging2` (
  `company` TEXT,
  `location` TEXT,
  `industry` TEXT,
  `total_laid_off` INT DEFAULT NULL,
  `percentage_laid_off` TEXT,
  `date` TEXT,
  `stage` TEXT,
  `country` TEXT,
  `funds_raised_millions` INT DEFAULT NULL,
  `row_num` INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Identify exact duplicate rows across all business attributes
INSERT INTO layoffs_staging2
SELECT *,
       ROW_NUMBER() OVER (
           PARTITION BY company, location, industry, total_laid_off,
                        percentage_laid_off, `date`, stage, country, funds_raised_millions
       ) AS row_num
FROM layoffs_staging;

-- Purge duplicate records (keeping only the first occurrence)
DELETE FROM layoffs_staging2
WHERE row_num > 1;

-- =============================================================================
-- STEP 3: String & Category Standardization
-- Business Purpose: Standardize naming conventions to prevent fragmented grouping
--                  during aggregation and BI reporting.
-- =============================================================================

-- 1. Trim leading and trailing whitespace from company names
UPDATE layoffs_staging2
SET company = TRIM(company);

-- 2. Consolidate crypto industry variants (e.g., 'Crypto Currency' -> 'Crypto')
UPDATE layoffs_staging2
SET industry = 'Crypto'
WHERE industry LIKE 'Crypto%';

-- 3. Standardize country names (e.g., remove trailing periods from 'United States.')
UPDATE layoffs_staging2
SET country = TRIM(TRAILING '.' FROM country)
WHERE country LIKE 'United States%';

-- =============================================================================
-- STEP 4: Date Parsing & Schema Type Optimization
-- Business Purpose: Convert raw string dates to standard SQL DATE types to enable 
--                  time-series analysis and monthly rolling metrics.
-- =============================================================================

-- Transform string formatted dates ('MM/DD/YYYY') into standard ISO format ('YYYY-MM-DD')
UPDATE layoffs_staging2
SET `date` = STR_TO_DATE(`date`, '%m/%d/%Y')
WHERE `date` IS NOT NULL AND `date` != '';

-- Alter column data type from TEXT to DATE
ALTER TABLE layoffs_staging2
MODIFY COLUMN `date` DATE;

-- =============================================================================
-- STEP 5: Missing Value Handling & Data Imputation
-- Business Purpose: Maximize data completeness by backfilling missing industry
--                  labels using verified historical records for the same company.
-- =============================================================================

-- Standardize empty string entries into NULL values for consistency
UPDATE layoffs_staging2
SET industry = NULL
WHERE industry = '';

-- Backfill missing industry values using Self-JOIN on matching company names
UPDATE layoffs_staging2 t1
JOIN layoffs_staging2 t2
  ON t1.company = t2.company
SET t1.industry = t2.industry
WHERE t1.industry IS NULL
  AND t2.industry IS NOT NULL;


-- =============================================================================
-- STEP 6: Final Schema Cleanup
-- Business Purpose: Drop operational metadata columns used during processing
--                  to prepare the clean table for downstream EDA and modeling.
-- =============================================================================

ALTER TABLE layoffs_staging2
DROP COLUMN row_num;

-- Verification of final clean dataset state
SELECT * 
FROM layoffs_staging2;

