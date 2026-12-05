# Leukemia Insights - build guide (step by step)

Everything below was run end to end on SQL Server 2025 (Developer and Express both work).

## 0. What you need
- SQL Server (Developer or Express) and **SQL Server Management Studio (SSMS)**
- **ODBC Driver 18 for SQL Server**
- Python 3.10+ and the packages: `pip install -r requirements.txt`
- Notebooks and tests (optional): `pip install -r requirements-dev.txt` (Jupyter, matplotlib, lifelines, pytest)
- The data file `cancer_data.csv`

### Which server name do I use?
| Edition | Server name in SSMS and in the code |
|---|---|
| Developer (default instance) | `localhost` |
| Express | `localhost\SQLEXPRESS` |

The two are **separate servers**. Build the database on the one you will keep using, and use the same name everywhere:
- SSMS connection
- `SERVER = "..."` in `ml/train.ipynb` (settings cell)
- environment variable `DB_SERVER` when starting the site (only if not `localhost`):
  `$env:DB_SERVER = "localhost\SQLEXPRESS"`

Check which one you are connected to:
```sql
SELECT @@SERVERNAME AS ServerName, SERVERPROPERTY('Edition') AS Edition;
```

---

## 1. Build the database (SSMS, run the files in this order)

Open each file with **File > Open > File** and press **F5**.

| # | File | Run it on database | What you should see |
|---|---|---|---|
| 1 | `sql/01_create_database_and_schema.sql` | **master** | `Commands completed successfully`. After **Refresh**, `LeukemiaDW` appears. |
| 2 | `sql/02_load_csv_bulk.sql` | any (it switches itself) | `staged_rows = 290985` |
| 3 | `sql/03_transform_staging_to_star.sql` | any | `stg_rows 290985 / fact_rows 290985 / patients 287965` |
| 4 | `sql/04_reporting_views.sql` | any | one KPI row: `TotalCases 290985`, `MortalityPct 57.92` |
| 5 | `sql/05_analysis_queries.sql` | any | 15 result tabs (Q12 is `OrphanRows = 0`; Q13-Q15 show correct survival) |
| 6 | `sql/06_data_dictionary.sql` | any | `descriptions = 161`. Every table, column and view now has a description in SSMS (Properties > Extended Properties). |

Notes
- File 01 **drops and recreates** `LeukemiaDW`. Run it on `master`, otherwise SQL Server refuses to drop a database you are standing in.
- File 02 needs the CSV at `C:\LeukemiaData\cancer_data.csv` (edit `@CsvPath` at the top if you keep it elsewhere).
  If you get *Operating system error code 5 (Access is denied)*: give the SQL Server service account Read permission on that folder
  (`NT SERVICE\MSSQLSERVER` for Developer, `NT SERVICE\MSSQL$SQLEXPRESS` for Express), or use the Python loader below.
- File 03 can be re-run at any time; it empties and refills the dimensions and the fact table.
- Dates: SEER data covers 2000-2023.
- Survival numbers: use `rpt.vw_KM_Summary` (Kaplan-Meier). Plain percentages treat patients who are still alive as survivors forever; see `docs/DESIGN_NOTES.md`, section 5.

### Alternative to steps 1-4 (if BULK INSERT is blocked)
```powershell
python sql/load_csv_python.py "C:\path\to\cancer_data.csv"
python sql/load_csv_python.py "C:\path\to\cancer_data.csv" "localhost\SQLEXPRESS"     # for Express
```
It runs files 01, 03 and 04 and loads the CSV with pandas. Takes about 3 minutes. Then run files 05 and 06 in SSMS.

### Check the database (SSMS)
```sql
USE LeukemiaDW;

SELECT
    (SELECT COUNT(*) FROM fact.Diagnosis)      AS fact_rows,   -- 290985
    (SELECT COUNT(*) FROM dim.Patient)         AS patients,    -- 287965
    (SELECT COUNT(*) FROM rpt.vw_KPI_Overview) AS kpi_rows;    -- 1
```

### Database diagram inside SSMS
`LeukemiaDW` > right-click **Database Diagrams** > **New Database Diagram** > add every `dim.*` table, `fact.Diagnosis` and the `app.*` tables (not `stg.cancer_raw`).
The site also has an ERD (tab 6).

---

## 2. Train the model

Open the notebook and run all cells (top to bottom):
```powershell
cd ml
jupyter notebook train.ipynb
```
Set `SERVER` in the settings cell if you are not on `localhost`. Takes 2-5 minutes.
It creates `ml/models.joblib` and `ml/metrics.json`.

Expected result (test set, never seen during training):

| Death within | 1 month | 6 months | 12 months | 24 months | 36 months | 60 months |
|---|---|---|---|---|---|---|
| Test accuracy | ~0.909 | ~0.857 | ~0.826 | ~0.805 | ~0.796 | ~0.783 |
| Train accuracy | ~0.910 | ~0.857 | ~0.829 | ~0.812 | ~0.805 | ~0.790 |

Train and test are within 1 point of each other, so the models are not over-fitted.
The 1-month number looks high only because 90 % of patients survive the first month (guessing "survives" already scores 90.2 %).

### Extra notebooks (optional, for the report)
| Notebook | What it answers | Needs |
|---|---|---|
| `ml/model_evaluation.ipynb` | Are the probabilities calibrated? Which details matter? Does it work for every subgroup? Which cut-off? (saves charts in `ml/figures/`) | `matplotlib` |
| `ml/survival_model.ipynb` | A Cox survival model that uses **all** patients (also 2019-2023) and gives a full survival curve; compared with the classifiers | `lifelines` |

Run them from inside the `ml` folder like `train.ipynb`. Results found when they were run:
- 5-year model is well calibrated: the largest gap between predicted and observed risk in any of 10 groups is about 1 percentage point; Brier score 0.149 (always guessing the average gives 0.250).
- The most important details are leukemia type and age; chemotherapy comes third.
- Cox model ranking quality (C-index 0.79) equals the boosting model (0.80), and it uses 286,343 patients.

---

## 3. Run the website

```powershell
python app/server.py
```
Open http://127.0.0.1:5000

Optional settings (PowerShell, before the command):
```powershell
$env:DB_SERVER = "localhost\SQLEXPRESS"    # only if you use Express
$env:PORT = 5010                           # only if port 5000 is busy
```

Tabs: 1 Overview, 2 Leukemia types, 3 Patients & equity, 4 Treatment & outcomes (each with KPI cards and charts), 5 Risk predictor, 6 Data model & ML.

### Test the model with 20 ready-made patients
Tab 5 has a table of 20 test patients (also listed in `TEST_CASES.md`). **Load** fills the form; **Run all 20 (not saved)** checks all of them without touching the database.

### Check that predictions are saved
Use tab 5, press **Predict risk**, then in SSMS:
```sql
USE LeukemiaDW;

SELECT * FROM rpt.vw_WebAppPredictions ORDER BY PredictionKey DESC;
SELECT * FROM app.PredictionHorizon    ORDER BY PredictionKey DESC;    -- 6 rows per prediction
SELECT * FROM fact.Diagnosis           WHERE RecordSource = 'WEBAPP';
SELECT * FROM dim.Patient              WHERE PatientID LIKE 'WEB%';
```

---

## 4. Tests
72 automated checks on the database (row counts, keys, functional dependencies, Kaplan-Meier rules, data dictionary) and on the models (no over-fitting, calibration of behaviour, the 20 test patients):
```powershell
python -m pytest tests -q
```
Use `$env:DB_SERVER = "localhost\SQLEXPRESS"` first if you are on Express. Build the database and train the model before running them.

## 5. Documentation files
| File | Content |
|---|---|
| `docs/DATA_DICTIONARY.md` | every table, column and view with type, key and meaning |
| `docs/ERD.html` | entity-relationship diagram you can open by double-clicking (zoom with the wheel, drag to move, Print / PDF button) |
| `docs/ERD.md` | the same diagram as Mermaid text |
| `docs/DESIGN_NOTES.md` | star-schema design, normal form of every table, deliberate denormalisation, statistics warnings |
| `TEST_CASES.md` | the 20 ready-made patients for the Risk predictor |

---

## 6. Files

| Path | Purpose |
|---|---|
| `sql/01..06_*.sql` | database, load, transform, views, analysis queries, data dictionary |
| `sql/load_csv_python.py` | Python loader (alternative to BULK INSERT) |
| `sql/run_sql.py` | helper: `python sql/run_sql.py file.sql [database]` |
| `ml/train.ipynb` | model training notebook (58 small cells) |
| `ml/model_evaluation.ipynb`, `ml/survival_model.ipynb` | calibration / importance / subgroups, and a Cox survival model |
| `ml/figures/`, `ml/evaluation.json`, `ml/survival_report.json` | charts and numbers produced by those notebooks |
| `tests/` | pytest checks for the database and the models |
| `docs/` | data dictionary, ERD, design notes |
| `requirements.txt`, `requirements-dev.txt` | pinned package versions |
| `ml/models.joblib`, `ml/metrics.json` | created by training, read by the site |
| `app/server.py` | back-end (Flask): dashboard API, `/api/predict` |
| `app/static/index.html` | page, CSS and JavaScript (6 tabs) |
| `app/testcases.json` | the 20 test patients (read by the site) |
| `TEST_CASES.md` | the same 20 patients as a table you can read |
| `app/static/vendor/` | Chart.js and Mermaid (offline copies) |

## 7. Model: what it is and is not
- The data contains **only leukemia patients**, so it cannot say whether someone has cancer. It predicts **how soon death is likely** (within 1, 6, 12, 24, 36, 60 months) from information known at diagnosis.
- It is an educational project, not a medical device.
- Accuracy above ~80 % at 5 years is not possible from these columns without leakage (for example using "survival months", which is only known after the outcome).

## 8. Troubleshooting
| Problem | Fix |
|---|---|
| `Cannot drop database "LeukemiaDW" because it is currently in use` | run file 01 while on `master` |
| `Operating system error code 5` in file 02 | give the SQL service account Read access to the CSV folder, or use `load_csv_python.py` |
| Site shows empty cards | look at the terminal running `server.py`; usually the server name is wrong (`DB_SERVER`) |
| `Login failed` / certificate error | SSMS: tick *Trust server certificate*; code already uses it |
| `ModuleNotFoundError` | `pip install -r requirements.txt` |
| Port 5000 busy | `$env:PORT = 5010` |
| Tabs 2-4 are empty / "Could not load this section" | an OLD copy of the server is still running on that port. Close it (`Get-Process python \| Stop-Process`) or start on a new port, then reload the page with Ctrl+F5 |
| `models.joblib` not found | run the notebook (step 2) from inside the `ml` folder |
