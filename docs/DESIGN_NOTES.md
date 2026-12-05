# Design notes - LeukemiaDW

## 1. Model: star schema
- **Fact table:** `fact.Diagnosis`. Grain = one diagnosed tumour (a patient can have several rows).
- **Dimensions (16):** Patient, Sex, Race, Ethnicity, AgeGroup, DiagnosisYear, SiteGroup, LeukemiaType, DiagnosticConfirmation, Treatment, Outcome, MaritalStatus, ReportingSource, CoCStatus, Income, RuralUrban.
- **Keys:** every dimension has a small integer surrogate key (`TINYINT`/`SMALLINT`/`INT`, identity). `dim.DiagnosisYear` uses the year itself as key.
- **Layers:** `stg` (raw text) -> `dim`/`fact` (clean) -> `rpt` (views for analysis) ; `app` holds what the web site writes.
- Dimensions are **Type 1** (overwrite): the registry data is a static historical extract, so history tracking is not needed.

## 2. Normalisation, table by table

| Table | Normal form | Why |
|---|---|---|
| `stg.cancer_raw` | 0NF | Raw copy: repeated groups, duplicated columns (4 age recodes, 3 race recodes), everything text. |
| `dim.Sex`, `Ethnicity`, `MaritalStatus`, `ReportingSource`, `CoCStatus`, `DiagnosticConfirmation` | 3NF | One attribute, one key. |
| `dim.Race` | 3NF | `RaceGroup4` and `RaceGroup3` depend only on `RaceDetailed` (checked: no detailed race maps to two groups). |
| `dim.AgeGroup`, `Income`, `RuralUrban`, `DiagnosisYear` | 3NF | Sort order / broad group / era depend only on the key. |
| `dim.SiteGroup` + `dim.LeukemiaType` | 3NF | The lineage (Lymphoid / Myeloid / Other) depends on `SiteRecode2023`, not on the histology code, so it lives in its own table (`SiteGroup`). `LeukemiaType` keeps only attributes that depend on `HistCode` (checked in the data: a histology code never maps to two site recodes). |
| `dim.Patient` | 3NF | Sex, race and ethnicity are constant per patient, so they are stored once per patient, not once per tumour. |
| `fact.Diagnosis` | 3NF + deliberate redundancy | See section 3. |
| `dim.Treatment`, `dim.Outcome` | junk dimensions | See section 3. |
| `app.Prediction`, `app.PredictionHorizon` | 3NF | One prediction has 6 horizon rows (composite key `PredictionKey + HorizonMonths`). |

## 3. Deliberate departures from strict 3NF (and why)
1. **Junk dimensions `Treatment` and `Outcome`.** Four low-cardinality columns that always travel together are kept in one small table (a standard star-schema technique). Splitting them into four more tables would add joins to every query for no analytical benefit. Their rows are unique per combination (`UNIQUE` constraint), so there is no duplicated data.
2. **`IsDead` and `IsCancerDeath` in the fact table** can be derived from `dim.Outcome`. They are stored because every dashboard aggregates on them; this keeps the common GROUP BY to one table and lets the columnstore index compress them.
3. **`AgeYears` next to `AgeGroupKey`.** The band is derived from the age, but the model needs the exact age and the dashboards need the band.
4. **`SurvivalMonths` for living patients** is follow-up time, not survival time (censored). It is kept as it comes from the registry.

## 4. Query performance
- Primary keys and `UNIQUE` constraints on every natural value, so joins from staging use an index seek.
- Indexes are created **after** the bulk load (step 3.6) so the load is fast.
- A **nonclustered columnstore index** on `fact.Diagnosis` makes the dashboard GROUP BY queries run in milliseconds.
- Each reporting view joins only the dimensions it needs.

## 5. Statistics: things to know when reading the numbers
- **Censoring.** About 42 % of patients are still alive. For them `SurvivalMonths` is only follow-up time. Plain percentages such as "% dead" fall for recent diagnosis years just because those patients have had less time to die. The correct tools are provided:
  - `rpt.vw_KM_Curve` / `rpt.vw_KM_Summary` (Kaplan-Meier survival and median survival),
  - `Died5YPct` in `rpt.vw_CasesByYear` (5-year death share, only for years with 5 years of follow-up).
  - Example: overall median survival is **64 months** (Kaplan-Meier) versus 32 months when living patients are naively counted.
- **Treatment comparisons are observational.** Patients who receive chemotherapy are younger and fitter, so raw differences between treated and untreated do not show that a treatment works.
- **Mortality by marital status or income** is strongly linked to age; compare within age bands before drawing conclusions.
- The data contains **only leukemia patients**, so it cannot be used to decide whether someone has cancer.

## 6. Web-app rows
Patients entered through the site are stored with `RecordSource = 'WEBAPP'`, `OutcomeKey = NULL`, `SurvivalMonths = NULL`. Fields the form does not ask for get fixed defaults (hospital reporting source, no CoC flag, no surgery). All reporting views exclude web-app rows (`RecordSource = 'SEER'`), so entered patients never change the statistics.
