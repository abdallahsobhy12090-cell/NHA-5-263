/* =====================================================================
   STEP 3  -  TRANSFORM  staging  ->  dimensions  ->  fact
   ---------------------------------------------------------------------
   Re-runnable: it first empties the dimensions and the fact table,
   then refills them from stg.cancer_raw.
   Optimisation: indexes are created AFTER the load (faster insert).
   ===================================================================== */

USE LeukemiaDW;
GO

SET NOCOUNT ON;
GO


/* ---------------------------------------------------------------------
   3.0  Clean previous data (children first, parents last)
   --------------------------------------------------------------------- */

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'NCCI_Diagnosis' AND object_id = OBJECT_ID('fact.Diagnosis'))
    DROP INDEX NCCI_Diagnosis ON fact.Diagnosis;

IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Diagnosis_Patient' AND object_id = OBJECT_ID('fact.Diagnosis'))
    DROP INDEX IX_Diagnosis_Patient ON fact.Diagnosis;

DELETE FROM app.PredictionHorizon;
DELETE FROM app.Prediction;
DELETE FROM fact.Diagnosis;
DELETE FROM dim.Patient;

DELETE FROM dim.Sex;
DELETE FROM dim.Race;
DELETE FROM dim.Ethnicity;
DELETE FROM dim.AgeGroup;
DELETE FROM dim.DiagnosisYear;
DELETE FROM dim.LeukemiaType;
DELETE FROM dim.SiteGroup;
DELETE FROM dim.DiagnosticConfirmation;
DELETE FROM dim.Treatment;
DELETE FROM dim.Outcome;
DELETE FROM dim.MaritalStatus;
DELETE FROM dim.ReportingSource;
DELETE FROM dim.CoCStatus;
DELETE FROM dim.Income;
DELETE FROM dim.RuralUrban;

-- restart the identity counters so keys begin at 1 again
DBCC CHECKIDENT ('dim.Sex',                    RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dim.Race',                   RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dim.Ethnicity',              RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dim.AgeGroup',               RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dim.SiteGroup',              RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dim.LeukemiaType',           RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dim.DiagnosticConfirmation', RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dim.Treatment',              RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dim.Outcome',                RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dim.MaritalStatus',          RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dim.ReportingSource',        RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dim.CoCStatus',              RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dim.Income',                 RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dim.RuralUrban',             RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('dim.Patient',                RESEED, 0) WITH NO_INFOMSGS;
DBCC CHECKIDENT ('fact.Diagnosis',             RESEED, 0) WITH NO_INFOMSGS;
GO


/* ---------------------------------------------------------------------
   3.1  Simple dimensions: the distinct values of one column
   --------------------------------------------------------------------- */

INSERT INTO dim.Sex (Sex)
SELECT DISTINCT Sex
FROM stg.cancer_raw;

INSERT INTO dim.Ethnicity (RaceOrigin)
SELECT DISTINCT RaceOrigin
FROM stg.cancer_raw;

INSERT INTO dim.DiagnosticConfirmation (DiagConfirm)
SELECT DISTINCT DiagConfirm
FROM stg.cancer_raw;

INSERT INTO dim.MaritalStatus (MaritalStatus)
SELECT DISTINCT MaritalStatus
FROM stg.cancer_raw;

INSERT INTO dim.ReportingSource (ReportingSource)
SELECT DISTINCT ReportingSource
FROM stg.cancer_raw;

INSERT INTO dim.CoCStatus (CoCFlag)
SELECT DISTINCT CoCFlag
FROM stg.cancer_raw;


/* ---------------------------------------------------------------------
   3.2  Dimensions with several attributes
   --------------------------------------------------------------------- */

INSERT INTO dim.Race (RaceDetailed, RaceGroup4, RaceGroup3)
SELECT DISTINCT
    RaceDetailed,
    RaceGroup4,
    RaceGroup3
FROM stg.cancer_raw;

INSERT INTO dim.Treatment (Chemo, Radiation, NoSurgeryReason, SurgeryCode)
SELECT DISTINCT
    Chemo,
    Radiation,
    NoSurgeryReason,
    SurgeryCode
FROM stg.cancer_raw;

INSERT INTO dim.Outcome (VitalStatus, CauseSpecificDeath, OtherCauseDeath, CODSite)
SELECT DISTINCT
    VitalStatus,
    CauseSpecificDeath,
    OtherCauseDeath,
    CODSite
FROM stg.cancer_raw;

-- site groups: SiteRecode2023 -> lineage (Lymphoid / Myeloid / Other)
INSERT INTO dim.SiteGroup (SiteRecode2023, LineageGroup)
SELECT DISTINCT
    SiteRecode2023,
    CASE
        WHEN SiteRecode2023 LIKE '%Myelo%'                                  THEN 'Myeloid'
        WHEN SiteRecode2023 LIKE '%Lymphoid%'
          OR SiteRecode2023 LIKE '%lymphocytic%'
          OR SiteRecode2023 LIKE 'Plasma%'                                  THEN 'Lymphoid'
        ELSE 'Other / NOS'
    END
FROM stg.cancer_raw;

INSERT INTO dim.LeukemiaType
(
    HistCode,
    HistBehavior,
    SiteRecode2008,
    LymphoidRecode2021,
    SiteGroupKey
)
SELECT DISTINCT
    r.HistCode,
    r.HistBehavior,
    r.SiteRecode2008,
    r.LymphoidRecode2021,
    g.SiteGroupKey
FROM stg.cancer_raw AS r
JOIN dim.SiteGroup  AS g  ON g.SiteRecode2023 = r.SiteRecode2023;


/* ---------------------------------------------------------------------
   3.3  Ordered dimensions (a sort order is calculated)
   --------------------------------------------------------------------- */

-- Age groups, ordered by the first number in the label
INSERT INTO dim.AgeGroup (AgeGroup, SortOrder, BroadGroup)
SELECT
    AgeGroup,
    ROW_NUMBER() OVER (ORDER BY FirstAge),
    CASE
        WHEN FirstAge < 15 THEN 'Child (0-14)'
        WHEN FirstAge < 40 THEN 'Young adult (15-39)'
        WHEN FirstAge < 65 THEN 'Adult (40-64)'
        ELSE                    'Senior (65+)'
    END
FROM
(
    SELECT DISTINCT
        AgeGroup,
        TRY_CAST(LEFT(AgeGroup, 2) AS INT) AS FirstAge
    FROM stg.cancer_raw
) AS a;

-- Diagnosis years
INSERT INTO dim.DiagnosisYear (YearKey, Decade, Era)
SELECT
    y.YearNo,
    CAST(y.YearNo / 10 * 10 AS NVARCHAR(4)) + 's',
    CASE
        WHEN y.YearNo <= 2007 THEN 'Early (2000-2007)'
        WHEN y.YearNo <= 2015 THEN 'Middle (2008-2015)'
        ELSE                       'Recent (2016+)'
    END
FROM
(
    SELECT DISTINCT CAST(DxYear AS INT) AS YearNo
    FROM stg.cancer_raw
) AS y;

-- Income bands, ordered by the lower bound of the band
INSERT INTO dim.Income (IncomeBand, SortOrder)
SELECT
    IncomeBand,
    ROW_NUMBER() OVER (ORDER BY LowerBound)
FROM
(
    SELECT DISTINCT
        Income AS IncomeBand,
        CASE
            WHEN Income LIKE 'Unknown%' THEN -1
            WHEN Income LIKE '<%'       THEN 0
            ELSE CAST(REPLACE(REPLACE(SUBSTRING(Income, 2, CHARINDEX(' ', Income + ' ') - 2), ',', ''), '+', '') AS INT)
        END AS LowerBound
    FROM stg.cancer_raw
) AS i;

-- Rural / urban continuum codes
INSERT INTO dim.RuralUrban (RuralUrban, SortOrder, IsMetro)
SELECT DISTINCT
    RuralUrban,
    CASE
        WHEN RuralUrban LIKE '%ge 1 million%'                          THEN 1
        WHEN RuralUrban LIKE '%250,000 to 1 million%'                  THEN 2
        WHEN RuralUrban LIKE '%lt 250 thousand%'                       THEN 3
        WHEN RuralUrban LIKE 'Nonmetropolitan counties adjacent%'      THEN 4
        WHEN RuralUrban LIKE 'Nonmetropolitan counties not adjacent%'  THEN 5
        ELSE 6
    END,
    CASE
        WHEN RuralUrban LIKE 'Counties in metro%' THEN 1
        WHEN RuralUrban LIKE 'Nonmetro%'          THEN 0
        ELSE NULL
    END
FROM stg.cancer_raw;


/* ---------------------------------------------------------------------
   3.4  Patients (sex / race / ethnicity are constant for one patient)
   --------------------------------------------------------------------- */

INSERT INTO dim.Patient (PatientID, SexKey, RaceKey, EthnicityKey)
SELECT
    r.PatientID,
    MIN(s.SexKey),
    MIN(ra.RaceKey),
    MIN(e.EthnicityKey)
FROM stg.cancer_raw AS r
JOIN dim.Sex        AS s   ON s.Sex           = r.Sex
JOIN dim.Race       AS ra  ON ra.RaceDetailed = r.RaceDetailed
JOIN dim.Ethnicity  AS e   ON e.RaceOrigin    = r.RaceOrigin
GROUP BY r.PatientID;


/* ---------------------------------------------------------------------
   3.5  Fact table: replace every text value by its dimension key
   --------------------------------------------------------------------- */

INSERT INTO fact.Diagnosis
(
    PatientKey,  YearKey,        AgeGroupKey,   LeukemiaTypeKey,
    DiagConfirmKey,  TreatmentKey,  OutcomeKey,  MaritalKey,
    SourceKey,   CoCKey,         IncomeKey,     RuralUrbanKey,
    AgeYears,    SurvivalMonths, DaysToTreatment,  TumorCount,
    IsDead,      IsCancerDeath,  RecordSource
)
SELECT
    p.PatientKey,
    CAST(r.DxYear AS INT),
    ag.AgeGroupKey,
    lt.LeukemiaTypeKey,
    dc.DiagConfirmKey,
    tr.TreatmentKey,
    oc.OutcomeKey,
    ms.MaritalKey,
    rs.SourceKey,
    coc.CoCKey,
    inc.IncomeKey,
    ru.RuralUrbanKey,

    TRY_CAST(LEFT(r.AgeSingle90, 2) AS INT),     -- '63 years' -> 63,  '90+ years' -> 90
    TRY_CAST(r.SurvivalMonths  AS INT),          -- 'Unknown'  -> NULL
    TRY_CAST(r.TimeToTreatment AS INT),          -- 'Unable to calculate' -> NULL
    CAST(r.TumorCount AS INT),

    CASE WHEN r.VitalStatus = 'Dead' THEN 1 ELSE 0 END,
    CASE WHEN r.CauseSpecificDeath LIKE 'Dead (attributable to this%' THEN 1 ELSE 0 END,
    'SEER'
FROM stg.cancer_raw AS r
JOIN dim.Patient                 AS p    ON p.PatientID        = r.PatientID
JOIN dim.AgeGroup                AS ag   ON ag.AgeGroup        = r.AgeGroup
JOIN dim.LeukemiaType            AS lt   ON lt.HistCode        = r.HistCode
JOIN dim.DiagnosticConfirmation  AS dc   ON dc.DiagConfirm     = r.DiagConfirm
JOIN dim.Treatment               AS tr   ON tr.Chemo           = r.Chemo
                                        AND tr.Radiation       = r.Radiation
                                        AND tr.NoSurgeryReason = r.NoSurgeryReason
                                        AND tr.SurgeryCode     = r.SurgeryCode
JOIN dim.Outcome                 AS oc   ON oc.VitalStatus        = r.VitalStatus
                                        AND oc.CauseSpecificDeath = r.CauseSpecificDeath
                                        AND oc.OtherCauseDeath    = r.OtherCauseDeath
                                        AND oc.CODSite            = r.CODSite
JOIN dim.MaritalStatus           AS ms   ON ms.MaritalStatus   = r.MaritalStatus
JOIN dim.ReportingSource         AS rs   ON rs.ReportingSource = r.ReportingSource
JOIN dim.CoCStatus               AS coc  ON coc.CoCFlag        = r.CoCFlag
JOIN dim.Income                  AS inc  ON inc.IncomeBand     = r.Income
JOIN dim.RuralUrban              AS ru   ON ru.RuralUrban      = r.RuralUrban;
GO


/* ---------------------------------------------------------------------
   3.6  Indexes (created after the load)
        - ordinary indexes on the foreign keys used by joins
        - one columnstore index: makes GROUP BY dashboards very fast
   --------------------------------------------------------------------- */

CREATE INDEX IX_Diagnosis_Patient
    ON fact.Diagnosis (PatientKey);

CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_Diagnosis
    ON fact.Diagnosis
    (
        YearKey,  AgeGroupKey,  LeukemiaTypeKey,  DiagConfirmKey,
        TreatmentKey,  OutcomeKey,  MaritalKey,  SourceKey,
        CoCKey,  IncomeKey,  RuralUrbanKey,  PatientKey,
        AgeYears,  SurvivalMonths,  DaysToTreatment,  TumorCount,
        IsDead,  IsCancerDeath,  RecordSource
    );
GO


/* ---------------------------------------------------------------------
   3.7  Check the result
        expected:  stg_rows = 290985, fact_rows = 290985, patients = 287965
   --------------------------------------------------------------------- */

SELECT
    (SELECT COUNT(*) FROM stg.cancer_raw)   AS stg_rows,
    (SELECT COUNT(*) FROM fact.Diagnosis)   AS fact_rows,
    (SELECT COUNT(*) FROM dim.Patient)      AS patients;
GO
