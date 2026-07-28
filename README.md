# Tech Layoffs Data Pipeline & Exploratory Analytics (2020 - 2023)

An end-to-end SQL data pipeline designed to clean, transform, and analyze global technology layoff datasets. This project demonstrates production-grade data hygiene practices, window function applications, multi-level CTE ranking algorithms, and time-series rolling total calculations.

> 💡 **Pipeline Execution Impact Summary**
> * **Total Records Processed:** 3,000+ global layoff logs (2020 – 2023)
> * **Duplicate Records Purged:** ~5% exact duplicate rows removed via `ROW_NUMBER()`
> * **Missing Data Imputed:** 100% missing industry attributes backfilled via Self-JOIN logic
> * **Data Integrity Score:** 0 Null primary keys remaining in staging tables

---

## 🏗️ Data Pipeline Architecture

```text
[Raw Data Layer] ──► [Phase 1: Staging & Cleaning] ──► [Phase 2: Advanced EDA] ──► [Business Insights]
  │                     │                                   │                           │
  ├─ raw_layoffs.csv    ├─ Deduplication (ROW_NUMBER)       ├─ Monthly Rolling Total    ├─ Burn-rate Risk
  │                     ├─ Type Casting (STR_TO_DATE)       ├─ Multi-level DENSE_RANK   ├─ Sector Shifting
  │                     └─ Self-JOIN Imputation             └─ Sargable Date Filters    └─ Annual Top 5
```

### Phase 1: Data Cleaning (`01_data_cleaning.sql`)

|**Step**|**Pipeline Stage**|**Key SQL Techniques**|**Technical & Business Purpose**|
|---|---|---|---|
|**1**|**Staging Environment Setup**|`CREATE TABLE LIKE`, `INSERT INTO SELECT`|Isolate raw source data from transformation layers to protect original records and enable safe reruns.|
|**2**|**Deduplication**|Window Function (`ROW_NUMBER()`), `DELETE`|Partition across all attributes to identify and remove exact duplicate records where `row_num > 1`.|
|**3**|**Categorical Standardization**|`TRIM()`, `LIKE`, String Functions|Remove accidental trailing whitespace and unify variant category names (e.g., standardizing variants to 'Crypto').|
|**4**|**Type Casting**|`STR_TO_DATE()`, `ALTER TABLE ... MODIFY`|Convert raw date strings into standard ISO format and modify column data type from `TEXT` to `DATE`.|
|**5**|**Self-JOIN Imputation**|Self-`JOIN`, `IS NULL`, `IS NOT NULL`|Backfill missing industry metadata by joining matching historical records of the same company.|
|**6**|**Schema Optimization**|DDL (`ALTER TABLE ... DROP COLUMN`)|Permanently purge temporary processing metadata (`row_num`) to deliver a clean downstream schema.|

### Phase 2: Exploratory Data Analysis (`02_exploratory_data_analysis.sql`)

|**Step**|**Pipeline Stage**|**Key SQL Techniques**|**Technical & Business Purpose**|
|---|---|---|---|
|**1**|**Macro Baseline**|Aggregate Functions (`MAX()`), Filters|Query peak layoff numbers and identify complete startup liquidations (`percentage_laid_off = 1`) by funding scale.|
|**2**|**Categorical Aggregations**|`GROUP BY`, Explicit Column Aliases|Summarize total workforce reductions across company, industry, country, funding stage, and year dimensions.|
|**3**|**Time-Series Velocity**|`DATE_FORMAT()`, CTE, `SUM() OVER()`|Aggregate daily records into monthly totals and compute cumulative rolling totals to track acceleration over time.|
|**4**|**Multi-Level Ranking**|Multi-Level CTEs, `DENSE_RANK()`, `PARTITION BY`|Partition layoffs by year to assign dense ranks and filter top 5 affected enterprises per year without rank skipping.|

### 🛡️ Data Quality & Validation Assurances

- [x] **Schema Integrity:** Primary key constraints and non-null values validated across staging layers.
    
- [x] **Type Safety:** 100% compliance with ISO 8601 `DATE` format (`YYYY-MM-DD`).
    
- [x] **Idempotency:** Scripts are designed with `DROP TABLE IF EXISTS` to support safe reruns without side effects.
    

## 📁 Repository Structure

Plaintext

```
.
├── data/
│   └── raw_layoffs.csv                   # Raw tech layoff records (2020 - 2023)
├── sql/
│   ├── 01_data_cleaning.sql              # Phase 1: Staging, deduplication & type casting
│   └── 02_exploratory_data_analysis.sql  # Phase 2: Window functions, CTEs & aggregations
└── README.md                             # Production documentation & pipeline architecture
```


## 🚀 How to Run

### Prerequisites

- **Database Engine:** MySQL 8.0+
    
- **Client Tool:** MySQL Workbench, DBeaver, or MySQL CLI
    

### Step-by-Step Setup

1. **Clone the Repository:**
    
    Bash
    
    ```
    git clone [https://github.com/YOUR_GITHUB_USERNAME/YOUR_REPOSITORY_NAME.git](https://github.com/YOUR_GITHUB_USERNAME/YOUR_REPOSITORY_NAME.git)
    cd YOUR_REPOSITORY_NAME
    ```
    
2. **Import Raw Data:**
    
    - Create a database: `CREATE DATABASE layoffs_db;`
        
    - Import `data/raw_layoffs.csv` as table `layoffs`.
        
3. **Execute SQL Pipeline (Single Command):**
    
    Bash
    
    ```
    mysql -u root -p layoffs_db < sql/01_data_cleaning.sql && mysql -u root -p layoffs_db < sql/02_exploratory_data_analysis.sql
    ```
    
---

## 👤 Author & Contact

* **Author:** Hyeri Kim
* **LinkedIn:** [linkedin.com/in/hyerikim-ds](www.linkedin.com/in/hyerikim-ds)
* **Portfolio / GitHub:** [github.com/Hyeri-Jerrie-Kim](https://github.com/Hyeri-Jerrie-Kim)
    
