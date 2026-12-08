# Leukemia Insights | Power BI build specification

## Open and refresh

1. Keep the project at D:\Graduation_project\leukemia_project so that Power Query can resolve the ML artifacts. If moved, change the File.Contents paths for Model metrics, Evaluation, Feature importance and Survival evaluation in Transform data.
2. Open powerbi\Leukemia_Insights.pbip in standard Power BI Desktop. If your release exposes preview switches, enable Power BI Project (.pbip) save option and enhanced report format (PBIR) in File > Options and settings > Options > Preview features, restart Desktop and reopen.
3. Select Home > Refresh. For DESKTOP-HUGN7SG\SQLEXPRESS / LeukemiaDW choose Windows authentication with an account that can read fact, dim and rpt. Approve the included read-only native SELECT statements if prompted by Desktop. Local JSON is read under the current user's file permissions. Data source settings lets you edit credentials if an old choice is cached.
4. Select a diagnosis year or subgroup on the first page, then switch pages. The same five slicers are synchronized. Historical report charts respond to the slicers. The fixed model quality tables and the saved-prediction monitor have independent populations.
5. The historical fact is Import mode. Refresh reloads it and current JSON. The Predictions table uses DirectQuery to rpt.vw_WebAppPredictions. Requery the fifth page after saving a prediction in Flask (Refresh visuals if cached). A new saved record belongs to the operational history. Registry KPIs continue to cover SEER alone.
6. Desktop opens the project without a dataset cache. The optional SQL views in sql\08_powerbi_semantic_views.sql are for other consumers. No schema installation is required by the report. The optional metrics view reads the server-side ml\metrics.json with OPENROWSET and requires the SQL Server service account to be able to read that path and appropriate SQL bulk permissions for the caller. Never run the warehouse rebuild scripts to refresh this report.

## Data model

The definition folder contains the TMDL model. It holds M partitions, column types, relationships and explicit DAX measures. The standalone DAX file is a query with DEFINE MEASURE declarations and a smoke-test EVALUATE. To recreate a measure in Desktop use the individual expression in Modeling > New measure. RegisteredResources holds the packaged medical theme. The standalone file can also be applied via View > Themes > Browse for themes.

The grain of Diagnosis is one registry tumour. Multiple diagnoses may belong to the same person. Filters propagate one way from the unique dimension key to many fact rows. DiagnosisYear represents diagnosis year rather than an invented day-level date. RuralUrban supplies residence from IsMetro. Patient folds in Sex, Race and Ethnicity, and LeukemiaType folds in SiteGroup. Table and key names below refer to the model. Their corresponding warehouse dimensions use the same names.

| Fact foreign key | Unique dimension key |
|---|---|
| Diagnosis.PatientKey | Patient.PatientKey |
| Diagnosis.YearKey | DiagnosisYear.YearKey |
| Diagnosis.AgeGroupKey | AgeGroup.AgeGroupKey |
| Diagnosis.LeukemiaTypeKey | LeukemiaType.LeukemiaTypeKey |
| Diagnosis.DiagConfirmKey | DiagnosticConfirmation.DiagConfirmKey |
| Diagnosis.TreatmentKey | Treatment.TreatmentKey |
| Diagnosis.OutcomeKey | Outcome.OutcomeKey |
| Diagnosis.MaritalKey | MaritalStatus.MaritalKey |
| Diagnosis.SourceKey | ReportingSource.SourceKey |
| Diagnosis.CoCKey | CoCStatus.CoCKey |
| Diagnosis.IncomeKey | Income.IncomeKey |
| Diagnosis.RuralUrbanKey | RuralUrban.RuralUrbanKey |

Followup is a disconnected month axis extending through the maximum observed follow-up. Registry overview exposes the website’s original full-population indicators for reconciliation. Model metrics, feature importance, evaluation, survival evaluation and operational predictions have independent grains. The registry slicers have no statistical meaning for held-out model performance or the all-predictions monitor.

## Calculation and presentation notes

- Total diagnoses counts registry fact rows. Unique patients uses distinct PatientKey. Cancer-specific mortality averages the recorded 0/1 cancer death flag. Early mortality counts distinct patients with a death at 0–1 months divided by distinct patients with known duration and vital status.
- Kaplan–Meier starts with known nonnegative follow-up and known vital status. At each event month use 1 − deaths / at risk, retaining same-month censors in the risk set through the event. Multiply the steps. Five-year survival and the median return blank for unsupported horizons or an unreached median. Registry milestones are separately labeled and reproduce the website’s crude pre-2019 definition.
- Documented coverage is chemotherapy or a recorded radiation modality, following the Flask BI flags. The treatment-day median and delay rate use treated diagnoses with known nonnegative days. Delay is strictly greater than 30 days. Register timing bands for all diagnoses are shown separately.
- Gaps are five-year KM differences in percentage points. Compare highest minus lowest known income bracket and metro minus non-metro. If either arm is unavailable, display blank. Cohort priority is the equal-weight mean of early mortality, cancer-specific mortality and delay percentages, with at least 20 timed treatments. Top five is re-evaluated under the active slicers; ties break by case count, subtype, then age label. Use this descriptive ranking to select groups for review.
- Full-registry baseline measures clear slicers. Percentage-rate differences and rate YoY changes are percentage points. Diagnosis YoY is relative year-on-year change and requires a single year and a nonzero previous year.
- The primary model cards read the 60-month row of ml/metrics.json. Show ROC-AUC to three decimals and positive-class recall (death within the horizon) as a percentage. ml/evaluation.json represents a separate evaluation run. Its AUC is labeled separately. The survival evaluation section contains Cox concordance and calibration metrics.
- On the committee demo, show the complete registry, filter to a subtype, compare its survival and delay against the registry, then examine income, residence and the priority table. End on model discrimination and sensitivity. Demonstrate individual scoring in Flask, save a demonstration record only when authorized, then requery the operational monitor.
- Charts with an unsupported estimate show a gap. An empty historical slice has zero diagnoses and patients; rates with zero eligible denominator stay blank. An empty operational view has zero saved predictions.
- Acceptance checks after refresh: compare unfiltered diagnoses and patients with rpt.vw_KPI_Overview; compare the 5Y KM and median with rpt.vw_KM_Summary for All leukemia (allow for SQL rounding). Expect model AUC 0.865758719216253 and recall 0.7482761877774629. Reconcile the monitor count with SELECT COUNT(*) FROM rpt.vw_WebAppPredictions. Verify resetting all slicers restores the registry baseline.


## Visual layout

Use Ctrl+click on Slide or Details in Desktop. Sex gap is male minus female five-year KM in percentage points. A missing arm returns blank.

## Executive Overview

| Visual | Type | X, Y, W, H | Fields |
|---|---|---|---|
| rail | shape | 0, 0, 220, 1080 |  |
| Blood drop | image | 68, 24, 84, 84 |  |
| brand | textbox | 5, 111, 210, 44 |  |
| brand2 | textbox | 5, 145, 210, 44 |  |
| active | shape | 16, 225, 188, 46 |  |
| nav labelOverview | textbox | 19, 228, 184, 42 |  |
| Overview | actionButton | 16, 225, 188, 46 |  |
| nav labelSubtypes | textbox | 19, 291, 184, 42 |  |
| Subtypes | actionButton | 16, 288, 188, 46 |  |
| nav labelPatients & Equity | textbox | 19, 354, 184, 42 |  |
| Patients & Equity | actionButton | 16, 351, 188, 46 |  |
| nav labelTreatment | textbox | 19, 417, 184, 42 |  |
| Treatment | actionButton | 16, 414, 188, 46 |  |
| nav labelAI & Predictions | textbox | 19, 480, 184, 42 |  |
| AI & Predictions | actionButton | 16, 477, 188, 46 |  |
| framemain | shape | 16, 628, 188, 42 |  |
| selectmain | textbox | 18, 628, 184, 42 |  |
| Slide | actionButton | 16, 628, 188, 42 |  |
| framedetail | shape | 16, 680, 188, 42 |  |
| selectdetail | textbox | 18, 680, 184, 42 |  |
| Details | actionButton | 16, 680, 188, 42 |  |
| header | textbox | 245, 8, 430, 68 |  |
| subtitle | textbox | 246, 66, 450, 36 |  |
| accent | shape | 254, 106, 56, 3 |  |
| Diagnosis year | slicer | 1080, 26, 148, 84 | Values → DiagnosisYear.YearKey |
| Leukemia type | slicer | 1238, 26, 214, 84 | Values → LeukemiaType.SiteRecode2008 |
| Age group | slicer | 1462, 26, 150, 84 | Values → AgeGroup.AgeGroup |
| Residence | slicer | 1622, 26, 144, 84 | Values → RuralUrban.Residence |
| Sex | slicer | 1776, 26, 112, 84 | Values → Patient.Sex |
| plate Total diagnoses | shape | 245, 132, 540, 110 |  |
| badge Total diagnoses | shape | 257, 157, 60, 60 |  |
| icon Total diagnoses | textbox | 257, 160, 60, 53 |  |
| Total diagnoses | card | 319, 138, 354, 65 | Values → _Measures.Total diagnoses |
| caption Total diagnoses | textbox | 319, 199, 354, 40 |  |
| Total diagnoses delta | card | 673, 138, 112, 65 | Values → _Measures.Total diagnoses delta |
| caption Total diagnoses delta | textbox | 673, 199, 112, 40 |  |
| plate Unique patients | shape | 799, 132, 540, 110 |  |
| badge Unique patients | shape | 811, 157, 60, 60 |  |
| icon Unique patients | textbox | 811, 160, 60, 53 |  |
| Unique patients | card | 873, 138, 354, 65 | Values → _Measures.Unique patients |
| caption Unique patients | textbox | 873, 199, 354, 40 |  |
| Unique patients delta | card | 1227, 138, 112, 65 | Values → _Measures.Unique patients delta |
| caption Unique patients delta | textbox | 1227, 199, 112, 40 |  |
| plate Cancer-specific mortality | shape | 1353, 132, 540, 110 |  |
| badge Cancer-specific mortality | shape | 1365, 157, 60, 60 |  |
| icon Cancer-specific mortality | textbox | 1365, 160, 60, 53 |  |
| Cancer-specific mortality | card | 1427, 138, 354, 65 | Values → _Measures.Cancer-specific mortality |
| caption Cancer-specific mortality | textbox | 1427, 199, 354, 40 |  |
| Cancer-specific mortality delta | card | 1781, 138, 112, 65 | Values → _Measures.Cancer-specific mortality delta |
| caption Cancer-specific mortality delta | textbox | 1781, 199, 112, 40 |  |
| plate 5Y KM survival | shape | 245, 254, 540, 110 |  |
| badge 5Y KM survival | shape | 257, 279, 60, 60 |  |
| icon 5Y KM survival | textbox | 257, 282, 60, 53 |  |
| 5Y KM survival | card | 319, 260, 354, 65 | Values → _Measures.5Y KM survival |
| caption 5Y KM survival | textbox | 319, 321, 354, 40 |  |
| 5Y KM survival delta | card | 673, 260, 112, 65 | Values → _Measures.5Y KM survival delta |
| caption 5Y KM survival delta | textbox | 673, 321, 112, 40 |  |
| plate Median KM months | shape | 799, 254, 540, 110 |  |
| badge Median KM months | shape | 811, 279, 60, 60 |  |
| icon Median KM months | textbox | 811, 282, 60, 53 |  |
| Median KM months | card | 873, 260, 354, 65 | Values → _Measures.Median KM months |
| caption Median KM months | textbox | 873, 321, 354, 40 |  |
| Median KM months delta | card | 1227, 260, 112, 65 | Values → _Measures.Median KM months delta |
| caption Median KM months delta | textbox | 1227, 321, 112, 40 |  |
| plate Early mortality | shape | 1353, 254, 540, 110 |  |
| badge Early mortality | shape | 1365, 279, 60, 60 |  |
| icon Early mortality | textbox | 1365, 282, 60, 53 |  |
| Early mortality | card | 1427, 260, 354, 65 | Values → _Measures.Early mortality |
| caption Early mortality | textbox | 1427, 321, 354, 40 |  |
| Early mortality delta | card | 1781, 260, 112, 65 | Values → _Measures.Early mortality delta |
| caption Early mortality delta | textbox | 1781, 321, 112, 40 |  |
| Annual diagnosis trend | lineChart | 245, 380, 948, 362 | Category → DiagnosisYear.YearKey · Y → _Measures.Total diagnoses |
| Share of diagnoses by subtype | donutChart | 1209, 380, 686, 362 | Category → LeukemiaType.SiteRecode2008 · Y → _Measures.Total diagnoses |
| Survival and treatment delay by year | lineChart | 245, 758, 817, 298 | Category → DiagnosisYear.YearKey · Y → _Measures.5Y KM survival, _Measures.Delayed treatment |
| Year-over-year change | tableEx | 1078, 758, 817, 298 | Values → DiagnosisYear.YearKey, _Measures.Total diagnoses YoY, _Measures.5Y KM survival YoY, _Measures.Delayed treatment YoY |
| Age at diagnosis by year | lineChart | 245, 380, 539, 365 | Category → DiagnosisYear.YearKey · Y → _Measures.Mean diagnosis age |
| Subtype breakdown | clusteredColumnChart | 800, 380, 539, 365 | Category → LeukemiaType.SiteRecode2008 · Y → _Measures.Total diagnoses |
| Mortality and chemotherapy by diagnosis year | lineChart | 1355, 380, 540, 365 | Category → DiagnosisYear.YearKey · Y → _Measures.Mortality, _Measures.Chemotherapy |
| Filtered and full-registry comparison | tableEx | 245, 761, 1650, 132 | Values → _Measures.Total diagnoses, _Measures.Total diagnoses baseline, _Measures.Total diagnoses delta, _Measures.5Y KM survival, _Measures.5Y KM survival baseline, _Measures.5Y KM survival delta |
| Website overview · full registry | tableEx | 245, 909, 1650, 147 | Values → Registry overview.TotalCases, Registry overview.UniquePatients, Registry overview.MortalityPct, Registry overview.CancerSpecificMortalityPct, Registry overview.OtherCauseMortalityPct, Registry overview.MedianSurvivalMonths, Registry overview.AvgSurvivalMonths, Registry overview.AvgAgeAtDiagnosis, Registry overview.SeniorSharePct, Registry overview.ChildSharePct, Registry overview.MalePct, Registry overview.ChemoPct, Registry overview.RadiationPct, Registry overview.MultipleTumorPct, Registry overview.MetroResidentPct, Registry overview.MarriedPct, Registry overview.LabConfirmedPct, Registry overview.MedianDaysToTreatment, Registry overview.FiveYearSurvivalPct, Registry overview.DeathWithin1MonthPct, Registry overview.LeukemiaTypes, Registry overview.FirstYear, Registry overview.LastYear, Registry overview.KM_Survival1YPct, Registry overview.KM_Survival5YPct, Registry overview.KM_MedianSurvivalMonths |

## Leukemia Subtypes

| Visual | Type | X, Y, W, H | Fields |
|---|---|---|---|
| rail | shape | 0, 0, 220, 1080 |  |
| Blood drop | image | 68, 24, 84, 84 |  |
| brand | textbox | 5, 111, 210, 44 |  |
| brand2 | textbox | 5, 145, 210, 44 |  |
| nav labelOverview | textbox | 19, 228, 184, 42 |  |
| Overview | actionButton | 16, 225, 188, 46 |  |
| active | shape | 16, 288, 188, 46 |  |
| nav labelSubtypes | textbox | 19, 291, 184, 42 |  |
| Subtypes | actionButton | 16, 288, 188, 46 |  |
| nav labelPatients & Equity | textbox | 19, 354, 184, 42 |  |
| Patients & Equity | actionButton | 16, 351, 188, 46 |  |
| nav labelTreatment | textbox | 19, 417, 184, 42 |  |
| Treatment | actionButton | 16, 414, 188, 46 |  |
| nav labelAI & Predictions | textbox | 19, 480, 184, 42 |  |
| AI & Predictions | actionButton | 16, 477, 188, 46 |  |
| framemain | shape | 16, 628, 188, 42 |  |
| selectmain | textbox | 18, 628, 184, 42 |  |
| Slide | actionButton | 16, 628, 188, 42 |  |
| framedetail | shape | 16, 680, 188, 42 |  |
| selectdetail | textbox | 18, 680, 184, 42 |  |
| Details | actionButton | 16, 680, 188, 42 |  |
| header | textbox | 245, 8, 430, 68 |  |
| subtitle | textbox | 246, 66, 450, 36 |  |
| accent | shape | 254, 106, 56, 3 |  |
| Diagnosis year | slicer | 1080, 26, 148, 84 | Values → DiagnosisYear.YearKey |
| Leukemia type | slicer | 1238, 26, 214, 84 | Values → LeukemiaType.SiteRecode2008 |
| Age group | slicer | 1462, 26, 150, 84 | Values → AgeGroup.AgeGroup |
| Residence | slicer | 1622, 26, 144, 84 | Values → RuralUrban.Residence |
| Sex | slicer | 1776, 26, 112, 84 | Values → Patient.Sex |
| plate Subtype count | shape | 245, 132, 540, 110 |  |
| badge Subtype count | shape | 257, 157, 60, 60 |  |
| icon Subtype count | textbox | 257, 160, 60, 53 |  |
| Subtype count | card | 319, 138, 459, 65 | Values → _Measures.Subtype count |
| caption Subtype count | textbox | 319, 199, 459, 40 |  |
| plate Mean diagnosis age | shape | 799, 132, 540, 110 |  |
| badge Mean diagnosis age | shape | 811, 157, 60, 60 |  |
| icon Mean diagnosis age | textbox | 811, 160, 60, 53 |  |
| Mean diagnosis age | card | 873, 138, 459, 65 | Values → _Measures.Mean diagnosis age |
| caption Mean diagnosis age | textbox | 873, 199, 459, 40 |  |
| plate 5Y KM survival | shape | 1353, 132, 540, 110 |  |
| badge 5Y KM survival | shape | 1365, 157, 60, 60 |  |
| icon 5Y KM survival | textbox | 1365, 160, 60, 53 |  |
| 5Y KM survival | card | 1427, 138, 354, 65 | Values → _Measures.5Y KM survival |
| caption 5Y KM survival | textbox | 1427, 199, 354, 40 |  |
| 5Y KM survival delta | card | 1781, 138, 112, 65 | Values → _Measures.5Y KM survival delta |
| caption 5Y KM survival delta | textbox | 1781, 199, 112, 40 |  |
| Kaplan–Meier curves by subtype | lineChart | 245, 258, 817, 432 | Category → Followup.Month · Y → _Measures.KM survival · Series → LeukemiaType.SiteRecode2008 |
| Subtype shift over time | lineChart | 1078, 258, 817, 432 | Category → DiagnosisYear.YearKey · Y → _Measures.Total diagnoses · Series → LeukemiaType.SiteRecode2008 |
| Subtype and lineage profile | tableEx | 245, 706, 817, 350 | Values → LeukemiaType.LineageGroup, LeukemiaType.SiteRecode2008, _Measures.Mean diagnosis age, _Measures.Total diagnoses, _Measures.5Y KM survival, _Measures.Median KM months, _Measures.Delayed treatment |
| Subtype mortality comparison | clusteredColumnChart | 1078, 706, 817, 350 | Category → LeukemiaType.SiteRecode2008 · Y → _Measures.Mortality, _Measures.Cancer-specific mortality, _Measures.Other-cause mortality |
| Age at diagnosis distribution | clusteredColumnChart | 245, 258, 817, 295 | Category → AgeGroup.AgeGroup · Y → _Measures.Total diagnoses · Series → LeukemiaType.SiteRecode2008 |
| Five-year survival across diagnosis years | lineChart | 1078, 258, 817, 295 | Category → DiagnosisYear.YearKey · Y → _Measures.5Y KM survival · Series → LeukemiaType.SiteRecode2008 |
| Registry survival milestones · diagnoses through 2018 | clusteredColumnChart | 245, 569, 817, 306 | Category → LeukemiaType.SiteRecode2008 · Y → _Measures.1Y registry milestone, _Measures.3Y registry milestone, _Measures.5Y registry milestone |
| Age profile by subtype | tableEx | 1078, 569, 817, 306 | Values → LeukemiaType.SiteRecode2008, AgeGroup.BroadGroup, _Measures.Total diagnoses, _Measures.Mortality |
| Subtype indicators | tableEx | 245, 891, 1650, 165 | Values → _Measures.Subtype count, _Measures.Most frequent subtype, _Measures.Highest mortality subtype, _Measures.Best registry 5Y subtype, _Measures.Youngest subtype, _Measures.Lymphoid share, _Measures.Myeloid share |

## Patients & Health Equity

| Visual | Type | X, Y, W, H | Fields |
|---|---|---|---|
| rail | shape | 0, 0, 220, 1080 |  |
| Blood drop | image | 68, 24, 84, 84 |  |
| brand | textbox | 5, 111, 210, 44 |  |
| brand2 | textbox | 5, 145, 210, 44 |  |
| nav labelOverview | textbox | 19, 228, 184, 42 |  |
| Overview | actionButton | 16, 225, 188, 46 |  |
| nav labelSubtypes | textbox | 19, 291, 184, 42 |  |
| Subtypes | actionButton | 16, 288, 188, 46 |  |
| active | shape | 16, 351, 188, 46 |  |
| nav labelPatients & Equity | textbox | 19, 354, 184, 42 |  |
| Patients & Equity | actionButton | 16, 351, 188, 46 |  |
| nav labelTreatment | textbox | 19, 417, 184, 42 |  |
| Treatment | actionButton | 16, 414, 188, 46 |  |
| nav labelAI & Predictions | textbox | 19, 480, 184, 42 |  |
| AI & Predictions | actionButton | 16, 477, 188, 46 |  |
| framemain | shape | 16, 628, 188, 42 |  |
| selectmain | textbox | 18, 628, 184, 42 |  |
| Slide | actionButton | 16, 628, 188, 42 |  |
| framedetail | shape | 16, 680, 188, 42 |  |
| selectdetail | textbox | 18, 680, 184, 42 |  |
| Details | actionButton | 16, 680, 188, 42 |  |
| header | textbox | 245, 8, 430, 68 |  |
| subtitle | textbox | 246, 66, 450, 36 |  |
| accent | shape | 254, 106, 56, 3 |  |
| Diagnosis year | slicer | 1080, 26, 148, 84 | Values → DiagnosisYear.YearKey |
| Leukemia type | slicer | 1238, 26, 214, 84 | Values → LeukemiaType.SiteRecode2008 |
| Age group | slicer | 1462, 26, 150, 84 | Values → AgeGroup.AgeGroup |
| Residence | slicer | 1622, 26, 144, 84 | Values → RuralUrban.Residence |
| Sex | slicer | 1776, 26, 112, 84 | Values → Patient.Sex |
| plate Income survival gap | shape | 245, 132, 402, 110 |  |
| badge Income survival gap | shape | 257, 157, 60, 60 |  |
| icon Income survival gap | textbox | 257, 160, 60, 53 |  |
| Income survival gap | card | 319, 138, 216, 65 | Values → _Measures.Income survival gap |
| caption Income survival gap | textbox | 319, 199, 216, 40 |  |
| Income survival gap delta | card | 535, 138, 112, 65 | Values → _Measures.Income survival gap delta |
| caption Income survival gap delta | textbox | 535, 199, 112, 40 |  |
| plate Metro survival gap | shape | 661, 132, 402, 110 |  |
| badge Metro survival gap | shape | 673, 157, 60, 60 |  |
| icon Metro survival gap | textbox | 673, 160, 60, 53 |  |
| Metro survival gap | card | 735, 138, 216, 65 | Values → _Measures.Metro survival gap |
| caption Metro survival gap | textbox | 735, 199, 216, 40 |  |
| Metro survival gap delta | card | 951, 138, 112, 65 | Values → _Measures.Metro survival gap delta |
| caption Metro survival gap delta | textbox | 951, 199, 112, 40 |  |
| plate Mean diagnosis age | shape | 1077, 132, 402, 110 |  |
| badge Mean diagnosis age | shape | 1089, 157, 60, 60 |  |
| icon Mean diagnosis age | textbox | 1089, 160, 60, 53 |  |
| Mean diagnosis age | card | 1151, 138, 321, 65 | Values → _Measures.Mean diagnosis age |
| caption Mean diagnosis age | textbox | 1151, 199, 321, 40 |  |
| plate Sex survival gap | shape | 1493, 132, 402, 110 |  |
| badge Sex survival gap | shape | 1505, 157, 60, 60 |  |
| icon Sex survival gap | textbox | 1505, 160, 60, 53 |  |
| Sex survival gap | card | 1567, 138, 321, 65 | Values → _Measures.Sex survival gap |
| caption Sex survival gap | textbox | 1567, 199, 321, 40 |  |
| Survival across income tiers | clusteredColumnChart | 245, 258, 817, 282 | Category → Income.IncomeBand · Y → _Measures.5Y KM survival, _Measures.Mortality |
| Survival by residence | clusteredColumnChart | 1078, 258, 817, 282 | Category → RuralUrban.Residence · Y → _Measures.5Y KM survival, _Measures.Mortality |
| Age and mortality | clusteredColumnChart | 245, 556, 817, 265 | Category → AgeGroup.AgeGroup · Y → _Measures.Mortality, _Measures.Early mortality |
| Sex and mortality | clusteredColumnChart | 1078, 556, 817, 265 | Category → Patient.Sex · Y → _Measures.Mortality, _Measures.Cancer-specific mortality |
| Priority high-risk cohorts · top 5 with ≥20 timed treatments | tableEx | 245, 837, 1650, 219 | Values → LeukemiaType.SiteRecode2008, AgeGroup.AgeGroup, _Measures.Priority top five, _Measures.Priority · Total diagnoses, _Measures.Priority · Timed treatments, _Measures.Priority · Delayed treatment, _Measures.Priority · Early mortality, _Measures.Priority · Cancer-specific mortality |
| Racial groups | clusteredColumnChart | 245, 258, 817, 295 | Category → Patient.RaceGroup4 · Y → _Measures.Mortality |
| Marital status | clusteredColumnChart | 1078, 258, 817, 295 | Category → MaritalStatus.MaritalStatus · Y → _Measures.Mortality |
| Demographic case counts | tableEx | 245, 569, 817, 300 | Values → Patient.RaceOrigin, Patient.Sex, _Measures.Total diagnoses, _Measures.Mortality |
| County classification | tableEx | 1078, 569, 817, 300 | Values → RuralUrban.RuralUrban, _Measures.Total diagnoses, _Measures.5Y KM survival |
| Population indicators | tableEx | 245, 885, 1650, 171 | Values → _Measures.Senior share, _Measures.Child share, _Measures.Male share, _Measures.Metro residents, _Measures.Married share, _Measures.Income mortality spread |

## Treatment & Clinical Outcomes

| Visual | Type | X, Y, W, H | Fields |
|---|---|---|---|
| rail | shape | 0, 0, 220, 1080 |  |
| Blood drop | image | 68, 24, 84, 84 |  |
| brand | textbox | 5, 111, 210, 44 |  |
| brand2 | textbox | 5, 145, 210, 44 |  |
| nav labelOverview | textbox | 19, 228, 184, 42 |  |
| Overview | actionButton | 16, 225, 188, 46 |  |
| nav labelSubtypes | textbox | 19, 291, 184, 42 |  |
| Subtypes | actionButton | 16, 288, 188, 46 |  |
| nav labelPatients & Equity | textbox | 19, 354, 184, 42 |  |
| Patients & Equity | actionButton | 16, 351, 188, 46 |  |
| active | shape | 16, 414, 188, 46 |  |
| nav labelTreatment | textbox | 19, 417, 184, 42 |  |
| Treatment | actionButton | 16, 414, 188, 46 |  |
| nav labelAI & Predictions | textbox | 19, 480, 184, 42 |  |
| AI & Predictions | actionButton | 16, 477, 188, 46 |  |
| framemain | shape | 16, 628, 188, 42 |  |
| selectmain | textbox | 18, 628, 184, 42 |  |
| Slide | actionButton | 16, 628, 188, 42 |  |
| framedetail | shape | 16, 680, 188, 42 |  |
| selectdetail | textbox | 18, 680, 184, 42 |  |
| Details | actionButton | 16, 680, 188, 42 |  |
| header | textbox | 245, 8, 430, 68 |  |
| subtitle | textbox | 246, 66, 450, 36 |  |
| accent | shape | 254, 106, 56, 3 |  |
| Diagnosis year | slicer | 1080, 26, 148, 84 | Values → DiagnosisYear.YearKey |
| Leukemia type | slicer | 1238, 26, 214, 84 | Values → LeukemiaType.SiteRecode2008 |
| Age group | slicer | 1462, 26, 150, 84 | Values → AgeGroup.AgeGroup |
| Residence | slicer | 1622, 26, 144, 84 | Values → RuralUrban.Residence |
| Sex | slicer | 1776, 26, 112, 84 | Values → Patient.Sex |
| plate Treatment coverage | shape | 245, 132, 402, 110 |  |
| badge Treatment coverage | shape | 257, 157, 60, 60 |  |
| icon Treatment coverage | textbox | 257, 160, 60, 53 |  |
| Treatment coverage | card | 319, 138, 216, 65 | Values → _Measures.Treatment coverage |
| caption Treatment coverage | textbox | 319, 199, 216, 40 |  |
| Treatment coverage delta | card | 535, 138, 112, 65 | Values → _Measures.Treatment coverage delta |
| caption Treatment coverage delta | textbox | 535, 199, 112, 40 |  |
| plate Median treatment days | shape | 661, 132, 402, 110 |  |
| badge Median treatment days | shape | 673, 157, 60, 60 |  |
| icon Median treatment days | textbox | 673, 160, 60, 53 |  |
| Median treatment days | card | 735, 138, 216, 65 | Values → _Measures.Median treatment days |
| caption Median treatment days | textbox | 735, 199, 216, 40 |  |
| Median treatment days delta | card | 951, 138, 112, 65 | Values → _Measures.Median treatment days delta |
| caption Median treatment days delta | textbox | 951, 199, 112, 40 |  |
| plate Delayed treatment | shape | 1077, 132, 402, 110 |  |
| badge Delayed treatment | shape | 1089, 157, 60, 60 |  |
| icon Delayed treatment | textbox | 1089, 160, 60, 53 |  |
| Delayed treatment | card | 1151, 138, 216, 65 | Values → _Measures.Delayed treatment |
| caption Delayed treatment | textbox | 1151, 199, 216, 40 |  |
| Delayed treatment delta | card | 1367, 138, 112, 65 | Values → _Measures.Delayed treatment delta |
| caption Delayed treatment delta | textbox | 1367, 199, 112, 40 |  |
| plate Chemotherapy | shape | 1493, 132, 402, 110 |  |
| badge Chemotherapy | shape | 1505, 157, 60, 60 |  |
| icon Chemotherapy | textbox | 1505, 160, 60, 53 |  |
| Chemotherapy | card | 1567, 138, 321, 65 | Values → _Measures.Chemotherapy |
| caption Chemotherapy | textbox | 1567, 199, 321, 40 |  |
| Survival by treatment delay | clusteredColumnChart | 245, 258, 539, 388 | Category → Diagnosis.DelayBand · Y → _Measures.5Y KM survival |
| Causes of death | donutChart | 800, 258, 539, 388 | Category → Outcome.CODSite · Y → _Measures.Deaths |
| Radiation modality | clusteredColumnChart | 1355, 258, 540, 388 | Category → Treatment.Radiation · Y → _Measures.Total diagnoses |
| Median time to treatment · Subtype | clusteredColumnChart | 245, 662, 817, 394 | Category → LeukemiaType.SiteRecode2008 · Y → _Measures.Median treatment days |
| Median time to treatment · Age | clusteredColumnChart | 1078, 662, 817, 394 | Category → AgeGroup.AgeGroup · Y → _Measures.Median treatment days |
| Recorded causes of death | clusteredColumnChart | 245, 258, 539, 278 | Category → Outcome.CODSite · Y → _Measures.Deaths |
| Delay and survival by subtype | clusteredColumnChart | 800, 258, 539, 278 | Category → LeukemiaType.SiteRecode2008 · Y → _Measures.Delayed treatment, _Measures.5Y KM survival |
| Delay and survival by age | clusteredColumnChart | 1355, 258, 540, 278 | Category → AgeGroup.AgeGroup · Y → _Measures.Delayed treatment, _Measures.5Y KM survival |
| Chemotherapy and mortality | clusteredColumnChart | 245, 552, 817, 251 | Category → LeukemiaType.SiteRecode2008 · Y → _Measures.Mortality · Series → Treatment.Chemo |
| Treatment timing distribution | clusteredColumnChart | 1078, 552, 817, 251 | Category → Diagnosis.TimingBand · Y → _Measures.Total diagnoses |
| Reporting source | tableEx | 245, 819, 539, 237 | Values → ReportingSource.ReportingSource, _Measures.Total diagnoses, _Measures.Mortality |
| Time to treatment | tableEx | 800, 819, 539, 237 | Values → Diagnosis.DelayBand, _Measures.Total diagnoses, _Measures.Timed treatments, _Measures.Median treatment days, _Measures.Mortality |
| Clinical profile | tableEx | 1355, 819, 540, 237 | Values → _Measures.Registry radiation, _Measures.Observed treatment days, _Measures.Early deaths per diagnosis, _Measures.Lab confirmed, _Measures.Multiple tumours |

## AI Model & Live Predictions

| Visual | Type | X, Y, W, H | Fields |
|---|---|---|---|
| rail | shape | 0, 0, 220, 1080 |  |
| Blood drop | image | 68, 24, 84, 84 |  |
| brand | textbox | 5, 111, 210, 44 |  |
| brand2 | textbox | 5, 145, 210, 44 |  |
| nav labelOverview | textbox | 19, 228, 184, 42 |  |
| Overview | actionButton | 16, 225, 188, 46 |  |
| nav labelSubtypes | textbox | 19, 291, 184, 42 |  |
| Subtypes | actionButton | 16, 288, 188, 46 |  |
| nav labelPatients & Equity | textbox | 19, 354, 184, 42 |  |
| Patients & Equity | actionButton | 16, 351, 188, 46 |  |
| nav labelTreatment | textbox | 19, 417, 184, 42 |  |
| Treatment | actionButton | 16, 414, 188, 46 |  |
| active | shape | 16, 477, 188, 46 |  |
| nav labelAI & Predictions | textbox | 19, 480, 184, 42 |  |
| AI & Predictions | actionButton | 16, 477, 188, 46 |  |
| framemain | shape | 16, 628, 188, 42 |  |
| selectmain | textbox | 18, 628, 184, 42 |  |
| Slide | actionButton | 16, 628, 188, 42 |  |
| framedetail | shape | 16, 680, 188, 42 |  |
| selectdetail | textbox | 18, 680, 184, 42 |  |
| Details | actionButton | 16, 680, 188, 42 |  |
| header | textbox | 245, 8, 430, 68 |  |
| subtitle | textbox | 246, 66, 450, 36 |  |
| accent | shape | 254, 106, 56, 3 |  |
| Diagnosis year | slicer | 1080, 26, 148, 84 | Values → DiagnosisYear.YearKey |
| Leukemia type | slicer | 1238, 26, 214, 84 | Values → LeukemiaType.SiteRecode2008 |
| Age group | slicer | 1462, 26, 150, 84 | Values → AgeGroup.AgeGroup |
| Residence | slicer | 1622, 26, 144, 84 | Values → RuralUrban.Residence |
| Sex | slicer | 1776, 26, 112, 84 | Values → Patient.Sex |
| plate 5Y Model ROC-AUC | shape | 245, 132, 402, 110 |  |
| badge 5Y Model ROC-AUC | shape | 257, 157, 60, 60 |  |
| icon 5Y Model ROC-AUC | textbox | 257, 160, 60, 53 |  |
| 5Y Model ROC-AUC | card | 319, 138, 321, 65 | Values → _Measures.5Y Model ROC-AUC |
| caption 5Y Model ROC-AUC | textbox | 319, 199, 321, 40 |  |
| plate 5Y Model recall | shape | 661, 132, 402, 110 |  |
| badge 5Y Model recall | shape | 673, 157, 60, 60 |  |
| icon 5Y Model recall | textbox | 673, 160, 60, 53 |  |
| 5Y Model recall | card | 735, 138, 321, 65 | Values → _Measures.5Y Model recall |
| caption 5Y Model recall | textbox | 735, 199, 321, 40 |  |
| plate Saved predictions | shape | 1077, 132, 402, 110 |  |
| badge Saved predictions | shape | 1089, 157, 60, 60 |  |
| icon Saved predictions | textbox | 1089, 160, 60, 53 |  |
| Saved predictions | card | 1151, 138, 321, 65 | Values → _Measures.Saved predictions |
| caption Saved predictions | textbox | 1151, 199, 321, 40 |  |
| plate Latest prediction | shape | 1493, 132, 402, 110 |  |
| badge Latest prediction | shape | 1505, 157, 60, 60 |  |
| icon Latest prediction | textbox | 1505, 160, 60, 53 |  |
| Latest prediction | card | 1567, 138, 321, 65 | Values → _Measures.Latest prediction |
| caption Latest prediction | textbox | 1567, 199, 321, 40 |  |
| Held-out performance by horizon | lineChart | 245, 258, 817, 318 | Category → Model metrics.Horizon · Y → _Measures.Model ROC-AUC, _Measures.Model recall, _Measures.Test accuracy |
| Feature importance · AUC loss | clusteredBarChart | 1078, 258, 817, 318 | Category → Feature importance.feature · Y → _Measures.Feature AUC drop |
| Model metrics by forecast horizon | tableEx | 245, 592, 1650, 245 | Values → Model metrics.Horizon, _Measures.Train accuracy, _Measures.Test accuracy, _Measures.CV accuracy, _Measures.Majority baseline, _Measures.Balanced accuracy, _Measures.Model F1, _Measures.Model ROC-AUC, _Measures.Model recall |
| Saved web predictions · most recent first | tableEx | 245, 853, 1650, 203 | Values → Predictions.PredictedAt, Predictions.PredictionKey, Predictions.LeukemiaType, Predictions.PredictedClass, Predictions.Prob5Y, Predictions.EstimatedSurvival, Predictions.ModelVersion |
| Evaluation and calibration | tableEx | 245, 258, 1650, 183 | Values → Evaluation.test_accuracy, Evaluation.test_auc, Evaluation.brier_score, Evaluation.brier_score_of_always_guessing_the_average, Evaluation.largest_calibration_gap |
| Cox survival evaluation | tableEx | 245, 457, 1650, 184 | Values → Survival evaluation.patients_used, Survival evaluation.cox_c_index_all_test, Survival evaluation.cox_c_index_up_to_2018, Survival evaluation.boosting_c_index_up_to_2018, Survival evaluation.cox_calibration_max_gap_5y |
| Training population | tableEx | 245, 657, 1650, 166 | Values → Model metrics.TrainingCohort, Model metrics.TrainRows, Model metrics.TestRows |
| Prediction status | card | 245, 839, 1650, 217 | Values → _Measures.Prediction status |