/* =====================================================================
   STEP 6  -  DATA DICTIONARY INSIDE SQL SERVER (extended properties)
   Adds a MS_Description to every table, column and view, so SSMS shows
   it under  right-click > Properties > Extended Properties.
   Re-runnable.  Run it after step 4.
   ===================================================================== */

USE LeukemiaDW;
GO

CREATE OR ALTER PROCEDURE #SetDescription
    @Schema SYSNAME, @Object SYSNAME, @ObjectType NVARCHAR(10), @Column SYSNAME, @Text NVARCHAR(3000)
AS
BEGIN
    IF @Column IS NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM sys.extended_properties WHERE name = 'MS_Description' AND minor_id = 0 AND major_id = OBJECT_ID(QUOTENAME(@Schema) + '.' + QUOTENAME(@Object)))
            EXEC sys.sp_updateextendedproperty N'MS_Description', @Text, N'SCHEMA', @Schema, @ObjectType, @Object;
        ELSE
            EXEC sys.sp_addextendedproperty N'MS_Description', @Text, N'SCHEMA', @Schema, @ObjectType, @Object;
    END
    ELSE
    BEGIN
        IF EXISTS (SELECT 1 FROM sys.extended_properties ep JOIN sys.columns c ON c.object_id = ep.major_id AND c.column_id = ep.minor_id
                   WHERE ep.name = 'MS_Description' AND ep.major_id = OBJECT_ID(QUOTENAME(@Schema) + '.' + QUOTENAME(@Object)) AND c.name = @Column)
            EXEC sys.sp_updateextendedproperty N'MS_Description', @Text, N'SCHEMA', @Schema, @ObjectType, @Object, N'COLUMN', @Column;
        ELSE
            EXEC sys.sp_addextendedproperty N'MS_Description', @Text, N'SCHEMA', @Schema, @ObjectType, @Object, N'COLUMN', @Column;
    END
END;
GO

-- stg.cancer_raw
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', NULL, N'Raw copy of cancer_data.csv. Every column is text, one row per CSV line (290,985 rows). Source of all dimensions and the fact table.';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'AgeGroup', N'CSV column "Age recode with <1 year olds and 90+" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'Sex', N'CSV column "Sex" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'DxYear', N'CSV column "Year of diagnosis" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'RaceGroup4', N'CSV column "Race recode (W, B, AI, API)" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'SiteRecode2008', N'CSV column "Site recode ICD-O-3/WHO 2008" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'HistCode', N'CSV column "Histologic Type ICD-O-3" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'SiteRecode2023', N'CSV column "Site recode ICD-O-3 2023 Revision" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'LymphoidRecode2021', N'CSV column "Lymphoid neoplasm recode 2021 Revision" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'HistBehavior', N'CSV column "ICD-O-3 Hist/behav, malignant" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'DiagConfirm', N'CSV column "Diagnostic Confirmation" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'Chemo', N'CSV column "Chemotherapy recode (yes, no/unk)" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'Radiation', N'CSV column "Radiation recode" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'NoSurgeryReason', N'CSV column "Reason no cancer-directed surgery" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'SurgeryCode', N'CSV column "RX Summ--Surg Prim Site (1998-2022)" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'SurvivalMonths', N'CSV column "Survival months" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'VitalStatus', N'CSV column "Vital status recode (study cutoff used)" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'CauseSpecificDeath', N'CSV column "SEER cause-specific death classification" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'OtherCauseDeath', N'CSV column "SEER other cause of death classification" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'CODSite', N'CSV column "COD to site recode" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'AgeRecodeInfant', N'CSV column "Age recode with <1 year olds" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'RaceGroup3', N'CSV column "Race recode (White, Black, Other)" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'AgeSingle85', N'CSV column "Age recode with single ages and 85+" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'AgeSingle90', N'CSV column "Age recode with single ages and 90+" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'RaceDetailed', N'CSV column "Race recode (with detailed Asian and Native Hawaiian other PI)" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'ReportingSource', N'CSV column "Type of Reporting Source" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'MaritalStatus', N'CSV column "Marital status at diagnosis" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'CoCFlag', N'CSV column "CoC Accredited Flag (2018+)" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'PatientID', N'CSV column "Patient ID" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'Income', N'CSV column "Median household income inflation adj to 2024" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'RuralUrban', N'CSV column "Rural-Urban Continuum Code" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'RaceOrigin', N'CSV column "Race and origin recode (NHW, NHB, NHAIAN, NHAPI, Hispanic) - no total" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'TimeToTreatment', N'CSV column "Time from diagnosis to treatment in days recode" (raw text)';
EXEC #SetDescription N'stg', N'cancer_raw', N'TABLE', N'TumorCount', N'CSV column "Total number of in situ/malignant tumors for patient" (raw text)';

-- dim.Sex
EXEC #SetDescription N'dim', N'Sex', N'TABLE', NULL, N'Sex of the patient.';
EXEC #SetDescription N'dim', N'Sex', N'TABLE', N'SexKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'Sex', N'TABLE', N'Sex', N'Male or Female.';

-- dim.Race
EXEC #SetDescription N'dim', N'Race', N'TABLE', NULL, N'Race, detailed and grouped.';
EXEC #SetDescription N'dim', N'Race', N'TABLE', N'RaceKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'Race', N'TABLE', N'RaceDetailed', N'Detailed race (17 values, e.g. Chinese, Filipino, White).';
EXEC #SetDescription N'dim', N'Race', N'TABLE', N'RaceGroup4', N'Race in 5 groups: White, Black, American Indian/Alaska Native, Asian or Pacific Islander, Unknown.';
EXEC #SetDescription N'dim', N'Race', N'TABLE', N'RaceGroup3', N'Race in 4 groups: White, Black, Other, Unknown.';

-- dim.Ethnicity
EXEC #SetDescription N'dim', N'Ethnicity', N'TABLE', NULL, N'Race and Hispanic origin combined (6 values).';
EXEC #SetDescription N'dim', N'Ethnicity', N'TABLE', N'EthnicityKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'Ethnicity', N'TABLE', N'RaceOrigin', N'e.g. Non-Hispanic White, Hispanic (All Races).';

-- dim.Patient
EXEC #SetDescription N'dim', N'Patient', N'TABLE', NULL, N'One row per real patient. Sex, race and ethnicity do not change between a patient''s tumours, so they live here, not in the fact table.';
EXEC #SetDescription N'dim', N'Patient', N'TABLE', N'PatientKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'Patient', N'TABLE', N'PatientID', N'Registry patient number. Web-app patients get a WEB... id.';
EXEC #SetDescription N'dim', N'Patient', N'TABLE', N'SexKey', N'FK to dim.Sex.';
EXEC #SetDescription N'dim', N'Patient', N'TABLE', N'RaceKey', N'FK to dim.Race.';
EXEC #SetDescription N'dim', N'Patient', N'TABLE', N'EthnicityKey', N'FK to dim.Ethnicity.';

-- dim.AgeGroup
EXEC #SetDescription N'dim', N'AgeGroup', N'TABLE', NULL, N'Age at diagnosis in registry bands (20 values, ''00 years'' to ''90+ years'').';
EXEC #SetDescription N'dim', N'AgeGroup', N'TABLE', N'AgeGroupKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'AgeGroup', N'TABLE', N'AgeGroup', N'Registry age band.';
EXEC #SetDescription N'dim', N'AgeGroup', N'TABLE', N'SortOrder', N'1 = youngest band; use it to order charts.';
EXEC #SetDescription N'dim', N'AgeGroup', N'TABLE', N'BroadGroup', N'Child (0-14), Young adult (15-39), Adult (40-64) or Senior (65+).';

-- dim.DiagnosisYear
EXEC #SetDescription N'dim', N'DiagnosisYear', N'TABLE', NULL, N'Calendar year of diagnosis (2000-2023, plus the current year for web-app patients).';
EXEC #SetDescription N'dim', N'DiagnosisYear', N'TABLE', N'YearKey', N'The year itself (natural key).';
EXEC #SetDescription N'dim', N'DiagnosisYear', N'TABLE', N'Decade', N'e.g. 2010s.';
EXEC #SetDescription N'dim', N'DiagnosisYear', N'TABLE', N'Era', N'Early (2000-2007), Middle (2008-2015) or Recent (2016+).';

-- dim.SiteGroup
EXEC #SetDescription N'dim', N'SiteGroup', N'TABLE', NULL, N'Leukemia site group (2023 WHO revision) and its lineage. Split from dim.LeukemiaType so the lineage depends only on its own key (3NF).';
EXEC #SetDescription N'dim', N'SiteGroup', N'TABLE', N'SiteGroupKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'SiteGroup', N'TABLE', N'SiteRecode2023', N'Site recode ICD-O-3 2023 revision (7 values).';
EXEC #SetDescription N'dim', N'SiteGroup', N'TABLE', N'LineageGroup', N'Lymphoid, Myeloid or Other / NOS.';

-- dim.LeukemiaType
EXEC #SetDescription N'dim', N'LeukemiaType', N'TABLE', NULL, N'Leukemia type by histology code. Hierarchy: histology -> site recode 2008 -> site group.';
EXEC #SetDescription N'dim', N'LeukemiaType', N'TABLE', N'LeukemiaTypeKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'LeukemiaType', N'TABLE', N'HistCode', N'ICD-O-3 histologic type code (64 values, e.g. 9861).';
EXEC #SetDescription N'dim', N'LeukemiaType', N'TABLE', N'HistBehavior', N'Histology code with behaviour and name, e.g. ''9861/3: Acute myeloid leukemia, NOS''.';
EXEC #SetDescription N'dim', N'LeukemiaType', N'TABLE', N'SiteRecode2008', N'Main leukemia type used in the dashboards (9 values, e.g. Chronic Lymphocytic Leukemia).';
EXEC #SetDescription N'dim', N'LeukemiaType', N'TABLE', N'LymphoidRecode2021', N'Lymphoid neoplasm recode 2021 (14 values).';
EXEC #SetDescription N'dim', N'LeukemiaType', N'TABLE', N'SiteGroupKey', N'FK to dim.SiteGroup.';

-- dim.DiagnosticConfirmation
EXEC #SetDescription N'dim', N'DiagnosticConfirmation', N'TABLE', NULL, N'How the diagnosis was confirmed.';
EXEC #SetDescription N'dim', N'DiagnosticConfirmation', N'TABLE', N'DiagConfirmKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'DiagnosticConfirmation', N'TABLE', N'DiagConfirm', N'e.g. Positive histology, Clinical diagnosis only.';

-- dim.Treatment
EXEC #SetDescription N'dim', N'Treatment', N'TABLE', NULL, N'Junk dimension: the treatment flags that always travel together (one row per combination found in the data).';
EXEC #SetDescription N'dim', N'Treatment', N'TABLE', N'TreatmentKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'Treatment', N'TABLE', N'Chemo', N'Yes or No/Unknown.';
EXEC #SetDescription N'dim', N'Treatment', N'TABLE', N'Radiation', N'Radiation type or None/Unknown.';
EXEC #SetDescription N'dim', N'Treatment', N'TABLE', N'NoSurgeryReason', N'Why no cancer-directed surgery was done.';
EXEC #SetDescription N'dim', N'Treatment', N'TABLE', N'SurgeryCode', N'Surgery of primary site code (98 = none).';

-- dim.Outcome
EXEC #SetDescription N'dim', N'Outcome', N'TABLE', NULL, N'Junk dimension: vital status and cause of death. NULL in the fact table for web-app patients (outcome unknown).';
EXEC #SetDescription N'dim', N'Outcome', N'TABLE', N'OutcomeKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'Outcome', N'TABLE', N'VitalStatus', N'Alive or Dead at the study cutoff.';
EXEC #SetDescription N'dim', N'Outcome', N'TABLE', N'CauseSpecificDeath', N'Whether death is attributed to this leukemia.';
EXEC #SetDescription N'dim', N'Outcome', N'TABLE', N'OtherCauseDeath', N'Whether death is attributed to another cause.';
EXEC #SetDescription N'dim', N'Outcome', N'TABLE', N'CODSite', N'Cause of death group, e.g. Acute Myeloid Leukemia, Diseases of Heart, Alive.';

-- dim.MaritalStatus
EXEC #SetDescription N'dim', N'MaritalStatus', N'TABLE', NULL, N'Marital status at diagnosis.';
EXEC #SetDescription N'dim', N'MaritalStatus', N'TABLE', N'MaritalKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'MaritalStatus', N'TABLE', N'MaritalStatus', N'e.g. Married, Widowed, Single.';

-- dim.ReportingSource
EXEC #SetDescription N'dim', N'ReportingSource', N'TABLE', NULL, N'Type of source that reported the case.';
EXEC #SetDescription N'dim', N'ReportingSource', N'TABLE', N'SourceKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'ReportingSource', N'TABLE', N'ReportingSource', N'e.g. Hospital inpatient/outpatient or clinic.';

-- dim.CoCStatus
EXEC #SetDescription N'dim', N'CoCStatus', N'TABLE', NULL, N'Commission on Cancer accreditation of the reporting facility (2018 onwards).';
EXEC #SetDescription N'dim', N'CoCStatus', N'TABLE', N'CoCKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'CoCStatus', N'TABLE', N'CoCFlag', N'Accredited / not accredited / Blank(s) for earlier years.';

-- dim.Income
EXEC #SetDescription N'dim', N'Income', N'TABLE', NULL, N'Median household income band of the patient''s county (inflation adjusted to 2024).';
EXEC #SetDescription N'dim', N'Income', N'TABLE', N'IncomeKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'Income', N'TABLE', N'IncomeBand', N'e.g. $75,000 - $79,999.';
EXEC #SetDescription N'dim', N'Income', N'TABLE', N'SortOrder', N'Order of the bands (Unknown first, then lowest to highest).';

-- dim.RuralUrban
EXEC #SetDescription N'dim', N'RuralUrban', N'TABLE', NULL, N'Rural-Urban Continuum Code of the patient''s county.';
EXEC #SetDescription N'dim', N'RuralUrban', N'TABLE', N'RuralUrbanKey', N'Surrogate key.';
EXEC #SetDescription N'dim', N'RuralUrban', N'TABLE', N'RuralUrban', N'County type description.';
EXEC #SetDescription N'dim', N'RuralUrban', N'TABLE', N'SortOrder', N'Order from large metro to rural; 6 = unknown.';
EXEC #SetDescription N'dim', N'RuralUrban', N'TABLE', N'IsMetro', N'1 = metropolitan county, 0 = non-metropolitan, NULL = unknown.';

-- fact.Diagnosis
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', NULL, N'FACT TABLE. Grain: one row per diagnosed tumour. SEER rows come from the CSV; WEBAPP rows are patients entered through the web site (no outcome).';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'DiagnosisKey', N'Surrogate key.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'PatientKey', N'FK to dim.Patient.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'YearKey', N'FK to dim.DiagnosisYear.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'AgeGroupKey', N'FK to dim.AgeGroup.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'LeukemiaTypeKey', N'FK to dim.LeukemiaType.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'DiagConfirmKey', N'FK to dim.DiagnosticConfirmation.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'TreatmentKey', N'FK to dim.Treatment.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'OutcomeKey', N'FK to dim.Outcome (NULL for web-app rows).';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'MaritalKey', N'FK to dim.MaritalStatus.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'SourceKey', N'FK to dim.ReportingSource.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'CoCKey', N'FK to dim.CoCStatus.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'IncomeKey', N'FK to dim.Income.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'RuralUrbanKey', N'FK to dim.RuralUrban.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'AgeYears', N'Age in whole years (90 = 90 or older). Kept next to the age band on purpose: the model needs the number.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'SurvivalMonths', N'Months from diagnosis to death or to the end of follow-up. For living patients this is only follow-up time (censored).';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'DaysToTreatment', N'Days from diagnosis to first treatment; NULL when it could not be calculated.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'TumorCount', N'Number of in situ/malignant tumours the patient has had (patient level).';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'IsDead', N'1 = dead at the study cutoff. Derived from dim.Outcome, stored for speed.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'IsCancerDeath', N'1 = death attributed to this leukemia. Derived from dim.Outcome, stored for speed.';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'RecordSource', N'SEER (from the CSV) or WEBAPP (entered on the site).';
EXEC #SetDescription N'fact', N'Diagnosis', N'TABLE', N'CreatedAt', N'When the row was inserted.';

-- app.Prediction
EXEC #SetDescription N'app', N'Prediction', N'TABLE', NULL, N'One row per prediction made on the web site. Links to the web patient''s fact row.';
EXEC #SetDescription N'app', N'Prediction', N'TABLE', N'PredictionKey', N'Surrogate key.';
EXEC #SetDescription N'app', N'Prediction', N'TABLE', N'DiagnosisKey', N'FK to fact.Diagnosis (WEBAPP row).';
EXEC #SetDescription N'app', N'Prediction', N'TABLE', N'PredictedClass', N'High risk if the 5-year death probability is 50% or more, otherwise Low risk.';
EXEC #SetDescription N'app', N'Prediction', N'TABLE', N'EstimatedSurvival', N'Text such as ''Likely death within 12 months'' (first horizon with probability >= 50%).';
EXEC #SetDescription N'app', N'Prediction', N'TABLE', N'ModelName', N'Name of the model.';
EXEC #SetDescription N'app', N'Prediction', N'TABLE', N'ModelVersion', N'Model version.';
EXEC #SetDescription N'app', N'Prediction', N'TABLE', N'PredictedAt', N'Time of the prediction.';

-- app.PredictionHorizon
EXEC #SetDescription N'app', N'PredictionHorizon', N'TABLE', NULL, N'Death probability of one prediction at each time horizon (6 rows per prediction).';
EXEC #SetDescription N'app', N'PredictionHorizon', N'TABLE', N'PredictionKey', N'FK to app.Prediction.';
EXEC #SetDescription N'app', N'PredictionHorizon', N'TABLE', N'HorizonMonths', N'1, 6, 12, 24, 36 or 60.';
EXEC #SetDescription N'app', N'PredictionHorizon', N'TABLE', N'ProbabilityDeath', N'Probability (0-1) of dying within HorizonMonths of diagnosis.';

-- views
EXEC #SetDescription N'rpt', N'vw_DiagnosisFlat', N'VIEW', NULL, N'Fact table joined to every dimension (one flat row per tumour). Starting point for ad-hoc analysis.';
EXEC #SetDescription N'rpt', N'vw_Seer', N'VIEW', NULL, N'vw_DiagnosisFlat without web-app rows. Used for model training.';
EXEC #SetDescription N'rpt', N'vw_KM_Curve', N'VIEW', NULL, N'Kaplan-Meier survival curve per leukemia type and for ''All leukemia'' (Months, patients at risk, deaths, survival 0-1).';
EXEC #SetDescription N'rpt', N'vw_KM_Summary', N'VIEW', NULL, N'Kaplan-Meier survival at 1, 3, 5 years and median survival per leukemia type. The correct survival figures.';
EXEC #SetDescription N'rpt', N'vw_KPI_Overview', N'VIEW', NULL, N'One row with every headline KPI (cases, mortality, survival, age, treatment shares...). KM_* columns are the correct survival numbers.';
EXEC #SetDescription N'rpt', N'vw_CasesByYear', N'VIEW', NULL, N'Cases, mortality, age and chemo by diagnosis year. Died5YPct is the censoring-safe 5-year death share.';
EXEC #SetDescription N'rpt', N'vw_ByLeukemiaType', N'VIEW', NULL, N'Cases, mortality, survival months, age and chemo share per leukemia type.';
EXEC #SetDescription N'rpt', N'vw_ByLineage', N'VIEW', NULL, N'Cases and mortality for Lymphoid, Myeloid and Other leukemias.';
EXEC #SetDescription N'rpt', N'vw_TypeByYear', N'VIEW', NULL, N'Cases per year and leukemia type.';
EXEC #SetDescription N'rpt', N'vw_AgeTypeHeatmap', N'VIEW', NULL, N'Mortality by broad age group and leukemia type.';
EXEC #SetDescription N'rpt', N'vw_SurvivalMilestones', N'VIEW', NULL, N'Simple % alive at 1/3/5 years for patients diagnosed up to 2018 (see vw_KM_Summary for the censoring-correct version).';
EXEC #SetDescription N'rpt', N'vw_ByAgeGroup', N'VIEW', NULL, N'Cases and mortality per age band.';
EXEC #SetDescription N'rpt', N'vw_BySex', N'VIEW', NULL, N'Cases and mortality per sex.';
EXEC #SetDescription N'rpt', N'vw_ByRace', N'VIEW', NULL, N'Cases and mortality per race/origin group.';
EXEC #SetDescription N'rpt', N'vw_ByMarital', N'VIEW', NULL, N'Cases and mortality per marital status.';
EXEC #SetDescription N'rpt', N'vw_ByIncome', N'VIEW', NULL, N'Cases and mortality per county income band.';
EXEC #SetDescription N'rpt', N'vw_ByRuralUrban', N'VIEW', NULL, N'Cases and mortality per county type.';
EXEC #SetDescription N'rpt', N'vw_ByReportingSource', N'VIEW', NULL, N'Cases and mortality per reporting source.';
EXEC #SetDescription N'rpt', N'vw_ByRadiation', N'VIEW', NULL, N'Cases and mortality per radiation type.';
EXEC #SetDescription N'rpt', N'vw_ByTimeToTreatment', N'VIEW', NULL, N'Cases and mortality by delay from diagnosis to treatment.';
EXEC #SetDescription N'rpt', N'vw_ByChemo', N'VIEW', NULL, N'Mortality with and without chemotherapy per leukemia type.';
EXEC #SetDescription N'rpt', N'vw_TopCausesOfDeath', N'VIEW', NULL, N'Twelve most common causes of death among patients who died.';
EXEC #SetDescription N'rpt', N'vw_WebAppPredictions', N'VIEW', NULL, N'Predictions saved by the web site with the patient''s main details.';
GO

-- check: how many descriptions were stored
SELECT COUNT(*) AS descriptions FROM sys.extended_properties WHERE name = 'MS_Description' AND class = 1;
GO
