# Data dictionary - LeukemiaDW

Generated from the live database. The same descriptions are stored inside SQL Server (`sql/06_data_dictionary.sql`), so SSMS shows them under *Properties > Extended Properties*.

Layers: `stg` raw CSV | `dim` dimensions | `fact` fact table | `app` written by the web site | `rpt` views for dashboards.

## stg.cancer_raw

Raw copy of cancer_data.csv. Every column is text, one row per CSV line (290,985 rows). Source of all dimensions and the fact table.

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| AgeGroup | nvarchar(50) | yes |  | CSV column "Age recode with <1 year olds and 90+" (raw text) |
| Sex | nvarchar(20) | yes |  | CSV column "Sex" (raw text) |
| DxYear | nvarchar(10) | yes |  | CSV column "Year of diagnosis" (raw text) |
| RaceGroup4 | nvarchar(100) | yes |  | CSV column "Race recode (W, B, AI, API)" (raw text) |
| SiteRecode2008 | nvarchar(100) | yes |  | CSV column "Site recode ICD-O-3/WHO 2008" (raw text) |
| HistCode | nvarchar(10) | yes |  | CSV column "Histologic Type ICD-O-3" (raw text) |
| SiteRecode2023 | nvarchar(150) | yes |  | CSV column "Site recode ICD-O-3 2023 Revision" (raw text) |
| LymphoidRecode2021 | nvarchar(150) | yes |  | CSV column "Lymphoid neoplasm recode 2021 Revision" (raw text) |
| HistBehavior | nvarchar(250) | yes |  | CSV column "ICD-O-3 Hist/behav, malignant" (raw text) |
| DiagConfirm | nvarchar(150) | yes |  | CSV column "Diagnostic Confirmation" (raw text) |
| Chemo | nvarchar(30) | yes |  | CSV column "Chemotherapy recode (yes, no/unk)" (raw text) |
| Radiation | nvarchar(100) | yes |  | CSV column "Radiation recode" (raw text) |
| NoSurgeryReason | nvarchar(150) | yes |  | CSV column "Reason no cancer-directed surgery" (raw text) |
| SurgeryCode | nvarchar(20) | yes |  | CSV column "RX Summ--Surg Prim Site (1998-2022)" (raw text) |
| SurvivalMonths | nvarchar(20) | yes |  | CSV column "Survival months" (raw text) |
| VitalStatus | nvarchar(20) | yes |  | CSV column "Vital status recode (study cutoff used)" (raw text) |
| CauseSpecificDeath | nvarchar(100) | yes |  | CSV column "SEER cause-specific death classification" (raw text) |
| OtherCauseDeath | nvarchar(100) | yes |  | CSV column "SEER other cause of death classification" (raw text) |
| CODSite | nvarchar(150) | yes |  | CSV column "COD to site recode" (raw text) |
| AgeRecodeInfant | nvarchar(50) | yes |  | CSV column "Age recode with <1 year olds" (raw text) |
| RaceGroup3 | nvarchar(100) | yes |  | CSV column "Race recode (White, Black, Other)" (raw text) |
| AgeSingle85 | nvarchar(30) | yes |  | CSV column "Age recode with single ages and 85+" (raw text) |
| AgeSingle90 | nvarchar(30) | yes |  | CSV column "Age recode with single ages and 90+" (raw text) |
| RaceDetailed | nvarchar(100) | yes |  | CSV column "Race recode (with detailed Asian and Native Hawaiian other PI)" (raw text) |
| ReportingSource | nvarchar(150) | yes |  | CSV column "Type of Reporting Source" (raw text) |
| MaritalStatus | nvarchar(100) | yes |  | CSV column "Marital status at diagnosis" (raw text) |
| CoCFlag | nvarchar(100) | yes |  | CSV column "CoC Accredited Flag (2018+)" (raw text) |
| PatientID | nvarchar(20) | yes |  | CSV column "Patient ID" (raw text) |
| Income | nvarchar(60) | yes |  | CSV column "Median household income inflation adj to 2024" (raw text) |
| RuralUrban | nvarchar(150) | yes |  | CSV column "Rural-Urban Continuum Code" (raw text) |
| RaceOrigin | nvarchar(100) | yes |  | CSV column "Race and origin recode (NHW, NHB, NHAIAN, NHAPI, Hispanic) - no total" (raw text) |
| TimeToTreatment | nvarchar(40) | yes |  | CSV column "Time from diagnosis to treatment in days recode" (raw text) |
| TumorCount | nvarchar(10) | yes |  | CSV column "Total number of in situ/malignant tumors for patient" (raw text) |

## dim.Sex

Sex of the patient.

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| SexKey | tinyint | no | PK | Surrogate key. |
| Sex | nvarchar(20) | no |  | Male or Female. |

## dim.Race

Race, detailed and grouped.

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| RaceKey | tinyint | no | PK | Surrogate key. |
| RaceDetailed | nvarchar(100) | no |  | Detailed race (17 values, e.g. Chinese, Filipino, White). |
| RaceGroup4 | nvarchar(100) | no |  | Race in 5 groups: White, Black, American Indian/Alaska Native, Asian or Pacific Islander, Unknown. |
| RaceGroup3 | nvarchar(100) | no |  | Race in 4 groups: White, Black, Other, Unknown. |

## dim.Ethnicity

Race and Hispanic origin combined (6 values).

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| EthnicityKey | tinyint | no | PK | Surrogate key. |
| RaceOrigin | nvarchar(100) | no |  | e.g. Non-Hispanic White, Hispanic (All Races). |

## dim.Patient

One row per real patient. Sex, race and ethnicity do not change between a patient's tumours, so they live here, not in the fact table.

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| PatientKey | int | no | PK | Surrogate key. |
| PatientID | nvarchar(20) | no |  | Registry patient number. Web-app patients get a WEB... id. |
| SexKey | tinyint | no | FK | FK to dim.Sex. |
| RaceKey | tinyint | no | FK | FK to dim.Race. |
| EthnicityKey | tinyint | no | FK | FK to dim.Ethnicity. |

## dim.AgeGroup

Age at diagnosis in registry bands (20 values, '00 years' to '90+ years').

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| AgeGroupKey | tinyint | no | PK | Surrogate key. |
| AgeGroup | nvarchar(50) | no |  | Registry age band. |
| SortOrder | tinyint | no |  | 1 = youngest band; use it to order charts. |
| BroadGroup | nvarchar(30) | no |  | Child (0-14), Young adult (15-39), Adult (40-64) or Senior (65+). |

## dim.DiagnosisYear

Calendar year of diagnosis (2000-2023, plus the current year for web-app patients).

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| YearKey | smallint | no | PK | The year itself (natural key). |
| Decade | nvarchar(10) | no |  | e.g. 2010s. |
| Era | nvarchar(30) | no |  | Early (2000-2007), Middle (2008-2015) or Recent (2016+). |

## dim.SiteGroup

Leukemia site group (2023 WHO revision) and its lineage. Split from dim.LeukemiaType so the lineage depends only on its own key (3NF).

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| SiteGroupKey | tinyint | no | PK | Surrogate key. |
| SiteRecode2023 | nvarchar(150) | no |  | Site recode ICD-O-3 2023 revision (7 values). |
| LineageGroup | nvarchar(20) | no |  | Lymphoid, Myeloid or Other / NOS. |

## dim.LeukemiaType

Leukemia type by histology code. Hierarchy: histology -> site recode 2008 -> site group.

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| LeukemiaTypeKey | smallint | no | PK | Surrogate key. |
| HistCode | nvarchar(10) | no |  | ICD-O-3 histologic type code (64 values, e.g. 9861). |
| HistBehavior | nvarchar(250) | no |  | Histology code with behaviour and name, e.g. '9861/3: Acute myeloid leukemia, NOS'. |
| SiteRecode2008 | nvarchar(100) | no |  | Main leukemia type used in the dashboards (9 values, e.g. Chronic Lymphocytic Leukemia). |
| LymphoidRecode2021 | nvarchar(150) | no |  | Lymphoid neoplasm recode 2021 (14 values). |
| SiteGroupKey | tinyint | no | FK | FK to dim.SiteGroup. |

## dim.DiagnosticConfirmation

How the diagnosis was confirmed.

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| DiagConfirmKey | tinyint | no | PK | Surrogate key. |
| DiagConfirm | nvarchar(150) | no |  | e.g. Positive histology, Clinical diagnosis only. |

## dim.Treatment

Junk dimension: the treatment flags that always travel together (one row per combination found in the data).

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| TreatmentKey | smallint | no | PK | Surrogate key. |
| Chemo | nvarchar(30) | no |  | Yes or No/Unknown. |
| Radiation | nvarchar(100) | no |  | Radiation type or None/Unknown. |
| NoSurgeryReason | nvarchar(150) | no |  | Why no cancer-directed surgery was done. |
| SurgeryCode | nvarchar(20) | no |  | Surgery of primary site code (98 = none). |

## dim.Outcome

Junk dimension: vital status and cause of death. NULL in the fact table for web-app patients (outcome unknown).

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| OutcomeKey | smallint | no | PK | Surrogate key. |
| VitalStatus | nvarchar(20) | no |  | Alive or Dead at the study cutoff. |
| CauseSpecificDeath | nvarchar(100) | no |  | Whether death is attributed to this leukemia. |
| OtherCauseDeath | nvarchar(100) | no |  | Whether death is attributed to another cause. |
| CODSite | nvarchar(150) | no |  | Cause of death group, e.g. Acute Myeloid Leukemia, Diseases of Heart, Alive. |

## dim.MaritalStatus

Marital status at diagnosis.

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| MaritalKey | tinyint | no | PK | Surrogate key. |
| MaritalStatus | nvarchar(100) | no |  | e.g. Married, Widowed, Single. |

## dim.ReportingSource

Type of source that reported the case.

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| SourceKey | tinyint | no | PK | Surrogate key. |
| ReportingSource | nvarchar(150) | no |  | e.g. Hospital inpatient/outpatient or clinic. |

## dim.CoCStatus

Commission on Cancer accreditation of the reporting facility (2018 onwards).

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| CoCKey | tinyint | no | PK | Surrogate key. |
| CoCFlag | nvarchar(100) | no |  | Accredited / not accredited / Blank(s) for earlier years. |

## dim.Income

Median household income band of the patient's county (inflation adjusted to 2024).

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| IncomeKey | tinyint | no | PK | Surrogate key. |
| IncomeBand | nvarchar(60) | no |  | e.g. $75,000 - $79,999. |
| SortOrder | tinyint | no |  | Order of the bands (Unknown first, then lowest to highest). |

## dim.RuralUrban

Rural-Urban Continuum Code of the patient's county.

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| RuralUrbanKey | tinyint | no | PK | Surrogate key. |
| RuralUrban | nvarchar(150) | no |  | County type description. |
| SortOrder | tinyint | no |  | Order from large metro to rural; 6 = unknown. |
| IsMetro | bit | yes |  | 1 = metropolitan county, 0 = non-metropolitan, NULL = unknown. |

## fact.Diagnosis

FACT TABLE. Grain: one row per diagnosed tumour. SEER rows come from the CSV; WEBAPP rows are patients entered through the web site (no outcome).

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| DiagnosisKey | int | no | PK | Surrogate key. |
| PatientKey | int | no | FK | FK to dim.Patient. |
| YearKey | smallint | no | FK | FK to dim.DiagnosisYear. |
| AgeGroupKey | tinyint | no | FK | FK to dim.AgeGroup. |
| LeukemiaTypeKey | smallint | no | FK | FK to dim.LeukemiaType. |
| DiagConfirmKey | tinyint | no | FK | FK to dim.DiagnosticConfirmation. |
| TreatmentKey | smallint | no | FK | FK to dim.Treatment. |
| OutcomeKey | smallint | yes | FK | FK to dim.Outcome (NULL for web-app rows). |
| MaritalKey | tinyint | no | FK | FK to dim.MaritalStatus. |
| SourceKey | tinyint | no | FK | FK to dim.ReportingSource. |
| CoCKey | tinyint | no | FK | FK to dim.CoCStatus. |
| IncomeKey | tinyint | no | FK | FK to dim.Income. |
| RuralUrbanKey | tinyint | no | FK | FK to dim.RuralUrban. |
| AgeYears | smallint | yes |  | Age in whole years (90 = 90 or older). Kept next to the age band on purpose: the model needs the number. |
| SurvivalMonths | smallint | yes |  | Months from diagnosis to death or to the end of follow-up. For living patients this is only follow-up time (censored). |
| DaysToTreatment | smallint | yes |  | Days from diagnosis to first treatment; NULL when it could not be calculated. |
| TumorCount | tinyint | no |  | Number of in situ/malignant tumours the patient has had (patient level). |
| IsDead | bit | yes |  | 1 = dead at the study cutoff. Derived from dim.Outcome, stored for speed. |
| IsCancerDeath | bit | yes |  | 1 = death attributed to this leukemia. Derived from dim.Outcome, stored for speed. |
| RecordSource | nvarchar(10) | no |  | SEER (from the CSV) or WEBAPP (entered on the site). |
| CreatedAt | datetime2 | no |  | When the row was inserted. |

## app.Prediction

One row per prediction made on the web site. Links to the web patient's fact row.

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| PredictionKey | int | no | PK | Surrogate key. |
| DiagnosisKey | int | no | FK | FK to fact.Diagnosis (WEBAPP row). |
| PredictedClass | nvarchar(20) | no |  | High risk if the 5-year death probability is 50% or more, otherwise Low risk. |
| EstimatedSurvival | nvarchar(60) | no |  | Text such as 'Likely death within 12 months' (first horizon with probability >= 50%). |
| ModelName | nvarchar(60) | no |  | Name of the model. |
| ModelVersion | nvarchar(30) | no |  | Model version. |
| PredictedAt | datetime2 | no |  | Time of the prediction. |

## app.PredictionHorizon

Death probability of one prediction at each time horizon (6 rows per prediction).

| Column | Type | Null | Key | Description |
|---|---|---|---|---|
| PredictionKey | int | no | PK FK | FK to app.Prediction. |
| HorizonMonths | smallint | no | PK | 1, 6, 12, 24, 36 or 60. |
| ProbabilityDeath | decimal(6,5) | no |  | Probability (0-1) of dying within HorizonMonths of diagnosis. |

## Views (schema rpt)

| View | Purpose |
|---|---|
| rpt.vw_DiagnosisFlat | Fact table joined to every dimension (one flat row per tumour). Starting point for ad-hoc analysis. |
| rpt.vw_Seer | vw_DiagnosisFlat without web-app rows. Used for model training. |
| rpt.vw_KM_Curve | Kaplan-Meier survival curve per leukemia type and for 'All leukemia' (Months, patients at risk, deaths, survival 0-1). |
| rpt.vw_KM_Summary | Kaplan-Meier survival at 1, 3, 5 years and median survival per leukemia type. The correct survival figures. |
| rpt.vw_KPI_Overview | One row with every headline KPI (cases, mortality, survival, age, treatment shares...). KM_* columns are the correct survival numbers. |
| rpt.vw_CasesByYear | Cases, mortality, age and chemo by diagnosis year. Died5YPct is the censoring-safe 5-year death share. |
| rpt.vw_ByLeukemiaType | Cases, mortality, survival months, age and chemo share per leukemia type. |
| rpt.vw_ByLineage | Cases and mortality for Lymphoid, Myeloid and Other leukemias. |
| rpt.vw_TypeByYear | Cases per year and leukemia type. |
| rpt.vw_AgeTypeHeatmap | Mortality by broad age group and leukemia type. |
| rpt.vw_SurvivalMilestones | Simple % alive at 1/3/5 years for patients diagnosed up to 2018 (see vw_KM_Summary for the censoring-correct version). |
| rpt.vw_ByAgeGroup | Cases and mortality per age band. |
| rpt.vw_BySex | Cases and mortality per sex. |
| rpt.vw_ByRace | Cases and mortality per race/origin group. |
| rpt.vw_ByMarital | Cases and mortality per marital status. |
| rpt.vw_ByIncome | Cases and mortality per county income band. |
| rpt.vw_ByRuralUrban | Cases and mortality per county type. |
| rpt.vw_ByReportingSource | Cases and mortality per reporting source. |
| rpt.vw_ByRadiation | Cases and mortality per radiation type. |
| rpt.vw_ByTimeToTreatment | Cases and mortality by delay from diagnosis to treatment. |
| rpt.vw_ByChemo | Mortality with and without chemotherapy per leukemia type. |
| rpt.vw_TopCausesOfDeath | Twelve most common causes of death among patients who died. |
| rpt.vw_WebAppPredictions | Predictions saved by the web site with the patient's main details. |
