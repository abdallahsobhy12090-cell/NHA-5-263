# Leukemia Insights

SQL Server data warehouse + dashboards + machine-learning risk predictor, built from the SEER leukemia registry (290,985 records, 2000-2023).

```
cancer_data.csv -> SQL Server (LeukemiaDW) -> dashboards (Flask + HTML/JS) -> risk predictor (scikit-learn)
                                                   ^                                   |
                                                   +------ predictions saved ----------+
```

## Quick start
1. Run `sql/01` ... `sql/06` in SSMS, in order (details in **BUILD_GUIDE.md**).
2. Run `ml/train.ipynb` (all cells).
3. `python app/server.py`, then open http://127.0.0.1:5000

Full step-by-step instructions, expected results and troubleshooting: **[BUILD_GUIDE.md](BUILD_GUIDE.md)**

| Documentation | |
|---|---|
| [docs/DATA_DICTIONARY.md](docs/DATA_DICTIONARY.md) | every table and column explained |
| [docs/ERD.html](docs/ERD.html) | entity-relationship diagram (open in a browser) |
| [docs/DESIGN_NOTES.md](docs/DESIGN_NOTES.md) | design decisions, normal forms, statistics warnings |
| [TEST_CASES.md](TEST_CASES.md) | 20 ready-made patients for the predictor |

Quality checks: `python -m pytest tests -q` (72 tests).

## Database `LeukemiaDW`
| Schema | Contents |
|---|---|
| `stg` | `cancer_raw`: the CSV as text |
| `dim` | 16 dimension tables incl. `Patient` (normalised, 3NF; `Treatment` and `Outcome` are junk dimensions on purpose) |
| `fact` | `Diagnosis`: one row per diagnosed tumour (surrogate keys + measures) |
| `app` | `Prediction`, `PredictionHorizon`: written by the web site |
| `rpt` | views behind every dashboard (`vw_KPI_Overview`, `vw_By*`, ...) and Kaplan-Meier survival (`vw_KM_Curve`, `vw_KM_Summary`) |

Web-site input is stored in `dim.Patient`, `fact.Diagnosis` (`RecordSource = 'WEBAPP'`), `app.Prediction` and `app.PredictionHorizon`.

## Model
One gradient-boosting model per horizon: death within 1, 6, 12, 24, 36 and 60 months.
5-year model: test accuracy 78.3 %, AUC 0.87, train/test gap under 1 point (no over-fitting).
Only leukemia patients are in the data, so it predicts *timing of death risk*, not whether someone has cancer.
