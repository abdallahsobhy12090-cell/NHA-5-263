/* =====================================================================
   STEP 4  -  REPORTING VIEWS  (schema rpt)
   ---------------------------------------------------------------------
   Optimisation rules used in this file
     1. Each dashboard view reads the fact table and joins ONLY the
        dimensions it needs (no 15-table flat view for a simple GROUP BY).
     2. Joins use the integer surrogate keys.
     3. Web-app rows (no outcome yet) are removed with
        WHERE f.RecordSource = 'SEER'.
     4. Percentages are calculated with AVG over a 0/1 flag.
   ===================================================================== */

USE LeukemiaDW;
GO


/* =====================================================================
   4.1  FLAT VIEWS  (for ad-hoc analysis and for machine learning)
   ===================================================================== */

CREATE OR ALTER VIEW rpt.vw_DiagnosisFlat
AS
SELECT
    f.DiagnosisKey,
    p.PatientID,
    s.Sex,
    r.RaceDetailed,
    r.RaceGroup4,
    e.RaceOrigin,
    f.YearKey              AS DxYear,
    y.Decade,
    y.Era,
    ag.AgeGroup,
    ag.SortOrder           AS AgeSort,
    ag.BroadGroup,
    f.AgeYears,
    lt.HistCode,
    lt.SiteRecode2008      AS LeukemiaType,
    sg.SiteRecode2023,
    lt.LymphoidRecode2021,
    sg.LineageGroup,
    dc.DiagConfirm,
    t.Chemo,
    t.Radiation,
    t.NoSurgeryReason,
    t.SurgeryCode,
    o.VitalStatus,
    o.CauseSpecificDeath,
    o.CODSite,
    ms.MaritalStatus,
    rs.ReportingSource,
    coc.CoCFlag,
    inc.IncomeBand,
    inc.SortOrder          AS IncomeSort,
    ru.RuralUrban,
    ru.SortOrder           AS RuralSort,
    ru.IsMetro,
    f.SurvivalMonths,
    f.DaysToTreatment,
    f.TumorCount,
    f.IsDead,
    f.IsCancerDeath,
    f.RecordSource
FROM fact.Diagnosis AS f
JOIN dim.Patient                 AS p    ON p.PatientKey       = f.PatientKey
JOIN dim.Sex                     AS s    ON s.SexKey           = p.SexKey
JOIN dim.Race                    AS r    ON r.RaceKey          = p.RaceKey
JOIN dim.Ethnicity               AS e    ON e.EthnicityKey     = p.EthnicityKey
JOIN dim.DiagnosisYear           AS y    ON y.YearKey          = f.YearKey
JOIN dim.AgeGroup                AS ag   ON ag.AgeGroupKey     = f.AgeGroupKey
JOIN dim.LeukemiaType            AS lt   ON lt.LeukemiaTypeKey = f.LeukemiaTypeKey
JOIN dim.SiteGroup               AS sg   ON sg.SiteGroupKey    = lt.SiteGroupKey
JOIN dim.DiagnosticConfirmation  AS dc   ON dc.DiagConfirmKey  = f.DiagConfirmKey
JOIN dim.Treatment               AS t    ON t.TreatmentKey     = f.TreatmentKey
LEFT JOIN dim.Outcome            AS o    ON o.OutcomeKey       = f.OutcomeKey
JOIN dim.MaritalStatus           AS ms   ON ms.MaritalKey      = f.MaritalKey
JOIN dim.ReportingSource         AS rs   ON rs.SourceKey       = f.SourceKey
JOIN dim.CoCStatus               AS coc  ON coc.CoCKey         = f.CoCKey
JOIN dim.Income                  AS inc  ON inc.IncomeKey      = f.IncomeKey
JOIN dim.RuralUrban              AS ru   ON ru.RuralUrbanKey   = f.RuralUrbanKey;
GO

-- historical SEER records only (web-app rows have no outcome)
CREATE OR ALTER VIEW rpt.vw_Seer
AS
SELECT *
FROM rpt.vw_DiagnosisFlat
WHERE RecordSource = 'SEER';
GO


/* =====================================================================
   4.2  KAPLAN-MEIER SURVIVAL  (correct handling of patients still alive)
   ---------------------------------------------------------------------
   A patient who is alive is "censored": we only know they survived at least
   SurvivalMonths. Plain percentages treat them as survivors forever, which
   is wrong for recent diagnoses. Kaplan-Meier fixes this:
       S(t) = product over event months of (1 - deaths / patients still at risk)
   ===================================================================== */

CREATE OR ALTER VIEW rpt.vw_KM_Curve
AS
WITH Base AS
(
    SELECT
        lt.SiteRecode2008        AS Label,
        f.SurvivalMonths         AS Months,
        CAST(f.IsDead AS INT)    AS Died
    FROM fact.Diagnosis AS f
    JOIN dim.LeukemiaType AS lt  ON lt.LeukemiaTypeKey = f.LeukemiaTypeKey
    WHERE f.RecordSource = 'SEER'
      AND f.SurvivalMonths IS NOT NULL

    UNION ALL

    SELECT
        'All leukemia',
        f.SurvivalMonths,
        CAST(f.IsDead AS INT)
    FROM fact.Diagnosis AS f
    WHERE f.RecordSource = 'SEER'
      AND f.SurvivalMonths IS NOT NULL
),
Events AS
(
    SELECT
        Label,
        Months,
        SUM(Died)  AS Deaths,
        COUNT(*)   AS Leaving              -- deaths + censored at this month
    FROM Base
    GROUP BY Label, Months
),
AtRisk AS
(
    SELECT
        Label,
        Months,
        Deaths,
        SUM(Leaving) OVER (PARTITION BY Label ORDER BY Months DESC
                           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS NAtRisk
    FROM Events
),
Steps AS
(
    SELECT
        Label,
        Months,
        Deaths,
        NAtRisk,
        LOG(CASE WHEN Deaths >= NAtRisk THEN 1.0 ELSE 1.0 - 1.0 * Deaths / NAtRisk END) AS LogStep,
        CASE WHEN Deaths >= NAtRisk THEN 1 ELSE 0 END                                  AS EveryoneDied
    FROM AtRisk
)
SELECT
    Label,
    Months,
    NAtRisk,
    Deaths,
    CAST(
        CASE
            WHEN MAX(EveryoneDied) OVER (PARTITION BY Label ORDER BY Months
                                         ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) = 1 THEN 0
            ELSE EXP(SUM(LogStep) OVER (PARTITION BY Label ORDER BY Months
                                        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW))
        END
        AS DECIMAL(7,5)
    ) AS Survival
FROM Steps;
GO

-- one row per leukemia type (+ "All leukemia"): survival at 1 / 3 / 5 years and median survival
CREATE OR ALTER VIEW rpt.vw_KM_Summary
AS
SELECT
    Label,
    MAX(NAtRisk)                                                   AS Patients,
    CAST(100.0 * MIN(CASE WHEN Months <= 12 THEN Survival END) AS DECIMAL(5,2))   AS Survival1YPct,
    CAST(100.0 * MIN(CASE WHEN Months <= 36 THEN Survival END) AS DECIMAL(5,2))   AS Survival3YPct,
    CAST(100.0 * MIN(CASE WHEN Months <= 60 THEN Survival END) AS DECIMAL(5,2))   AS Survival5YPct,
    MIN(CASE WHEN Survival <= 0.5 THEN Months END)                 AS MedianSurvivalMonths   -- NULL = more than half still alive at the end of follow-up
FROM rpt.vw_KM_Curve
GROUP BY Label;
GO


/* =====================================================================
   4.3  KPI VIEW  -  one row, every headline number
   ===================================================================== */

CREATE OR ALTER VIEW rpt.vw_KPI_Overview
AS
WITH MedianSurvival AS
(
    SELECT DISTINCT
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY SurvivalMonths) OVER () AS Value
    FROM fact.Diagnosis
    WHERE RecordSource = 'SEER'
      AND SurvivalMonths IS NOT NULL
),
MedianDaysToTreatment AS
(
    SELECT DISTINCT
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY DaysToTreatment) OVER () AS Value
    FROM fact.Diagnosis
    WHERE RecordSource = 'SEER'
      AND DaysToTreatment IS NOT NULL
),
KaplanMeier AS
(
    SELECT Survival1YPct, Survival5YPct, MedianSurvivalMonths
    FROM rpt.vw_KM_Summary
    WHERE Label = 'All leukemia'
)
SELECT
    COUNT(*)                                                                        AS TotalCases,
    COUNT(DISTINCT f.PatientKey)                                                    AS UniquePatients,

    CAST(100.0 * AVG(CAST(f.IsDead        AS FLOAT)) AS DECIMAL(5,2))               AS MortalityPct,
    CAST(100.0 * AVG(CAST(f.IsCancerDeath AS FLOAT)) AS DECIMAL(5,2))               AS CancerSpecificMortalityPct,
    CAST(100.0 * AVG(CASE WHEN f.IsDead = 1 AND f.IsCancerDeath = 0 THEN 1.0 ELSE 0 END)
                                                     AS DECIMAL(5,2))               AS OtherCauseMortalityPct,

    (SELECT Value FROM MedianSurvival)                                              AS MedianSurvivalMonths,
    CAST(AVG(CAST(f.SurvivalMonths AS FLOAT)) AS DECIMAL(6,1))                      AS AvgSurvivalMonths,
    CAST(AVG(CAST(f.AgeYears       AS FLOAT)) AS DECIMAL(5,1))                      AS AvgAgeAtDiagnosis,

    CAST(100.0 * AVG(CASE WHEN ag.BroadGroup = 'Senior (65+)' THEN 1.0 ELSE 0 END) AS DECIMAL(5,2))  AS SeniorSharePct,
    CAST(100.0 * AVG(CASE WHEN ag.BroadGroup = 'Child (0-14)' THEN 1.0 ELSE 0 END) AS DECIMAL(5,2))  AS ChildSharePct,
    CAST(100.0 * AVG(CASE WHEN s.Sex = 'Male'                  THEN 1.0 ELSE 0 END) AS DECIMAL(5,2))  AS MalePct,
    CAST(100.0 * AVG(CASE WHEN t.Chemo = 'Yes'                 THEN 1.0 ELSE 0 END) AS DECIMAL(5,2))  AS ChemoPct,
    CAST(100.0 * AVG(CASE WHEN t.Radiation LIKE '%radiation%'
                            OR t.Radiation LIKE 'Beam%'        THEN 1.0 ELSE 0 END) AS DECIMAL(5,2))  AS RadiationPct,
    CAST(100.0 * AVG(CASE WHEN f.TumorCount > 1                THEN 1.0 ELSE 0 END) AS DECIMAL(5,2))  AS MultipleTumorPct,
    CAST(100.0 * AVG(CASE WHEN ru.IsMetro = 1                  THEN 1.0 ELSE 0 END) AS DECIMAL(5,2))  AS MetroResidentPct,
    CAST(100.0 * AVG(CASE WHEN ms.MaritalStatus LIKE 'Married%' THEN 1.0 ELSE 0 END) AS DECIMAL(5,2)) AS MarriedPct,
    CAST(100.0 * AVG(CASE WHEN dc.DiagConfirm LIKE 'Pos%'      THEN 1.0 ELSE 0 END) AS DECIMAL(5,2))  AS LabConfirmedPct,

    (SELECT Value FROM MedianDaysToTreatment)                                       AS MedianDaysToTreatment,

    -- 5-year survival: only patients diagnosed up to 2018 have 5 years of follow-up
    CAST(100.0 * SUM(CASE WHEN f.YearKey <= 2018 AND (f.SurvivalMonths >= 60 OR f.IsDead = 0) THEN 1.0 ELSE 0 END)
                / NULLIF(SUM(CASE WHEN f.YearKey <= 2018 THEN 1.0 ELSE 0 END), 0)
                                                     AS DECIMAL(5,2))               AS FiveYearSurvivalPct,

    CAST(100.0 * AVG(CASE WHEN f.IsDead = 1 AND f.SurvivalMonths <= 1 THEN 1.0 ELSE 0 END)
                                                     AS DECIMAL(5,2))               AS DeathWithin1MonthPct,

    COUNT(DISTINCT lt.SiteRecode2008)                                               AS LeukemiaTypes,
    MIN(f.YearKey)                                                                  AS FirstYear,
    MAX(f.YearKey)                                                                  AS LastYear,

    -- correct survival figures (Kaplan-Meier, see 4.2)
    MAX(km.Survival1YPct)                                                           AS KM_Survival1YPct,
    MAX(km.Survival5YPct)                                                           AS KM_Survival5YPct,
    MAX(km.MedianSurvivalMonths)                                                    AS KM_MedianSurvivalMonths
FROM fact.Diagnosis AS f
CROSS JOIN KaplanMeier    AS km
JOIN dim.Patient          AS p    ON p.PatientKey       = f.PatientKey
JOIN dim.Sex              AS s    ON s.SexKey           = p.SexKey
JOIN dim.AgeGroup         AS ag   ON ag.AgeGroupKey     = f.AgeGroupKey
JOIN dim.LeukemiaType     AS lt   ON lt.LeukemiaTypeKey = f.LeukemiaTypeKey
JOIN dim.Treatment        AS t    ON t.TreatmentKey     = f.TreatmentKey
JOIN dim.MaritalStatus    AS ms   ON ms.MaritalKey      = f.MaritalKey
JOIN dim.RuralUrban       AS ru   ON ru.RuralUrbanKey   = f.RuralUrbanKey
JOIN dim.DiagnosticConfirmation AS dc ON dc.DiagConfirmKey = f.DiagConfirmKey
WHERE f.RecordSource = 'SEER';
GO


/* =====================================================================
   4.4  TIME AND LEUKEMIA TYPE
   ===================================================================== */

CREATE OR ALTER VIEW rpt.vw_CasesByYear
AS
SELECT
    f.YearKey                                                           AS DxYear,
    COUNT(*)                                                            AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead AS FLOAT)) AS DECIMAL(5,2))          AS MortalityPct,
    CAST(AVG(CAST(f.AgeYears AS FLOAT)) AS DECIMAL(5,1))                AS AvgAge,
    CAST(100.0 * AVG(CASE WHEN t.Chemo = 'Yes' THEN 1.0 ELSE 0 END) AS DECIMAL(5,2))  AS ChemoPct,

    -- MortalityPct falls for recent years only because those patients have had less time to die.
    -- Died5YPct is the fair comparison: share who died within 5 years, only for years with 5 years of follow-up.
    CAST(CASE WHEN f.YearKey <= 2018
              THEN 100.0 * AVG(CASE WHEN f.IsDead = 1 AND f.SurvivalMonths < 60 THEN 1.0 ELSE 0 END) END
         AS DECIMAL(5,2))                                                              AS Died5YPct,
    CAST(AVG(CAST(f.SurvivalMonths AS FLOAT)) AS DECIMAL(6,1))                         AS AvgFollowUpMonths
FROM fact.Diagnosis AS f
JOIN dim.Treatment  AS t  ON t.TreatmentKey = f.TreatmentKey
WHERE f.RecordSource = 'SEER'
GROUP BY f.YearKey;
GO

CREATE OR ALTER VIEW rpt.vw_ByLeukemiaType
AS
SELECT
    lt.SiteRecode2008                                                   AS Label,
    MIN(sg.LineageGroup)                                                AS LineageGroup,
    COUNT(*)                                                            AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead        AS FLOAT)) AS DECIMAL(5,2))   AS MortalityPct,
    CAST(100.0 * AVG(CAST(f.IsCancerDeath AS FLOAT)) AS DECIMAL(5,2))   AS CancerDeathPct,
    CAST(AVG(CAST(f.SurvivalMonths AS FLOAT)) AS DECIMAL(6,1))          AS AvgSurvivalMonths,
    CAST(AVG(CAST(f.AgeYears       AS FLOAT)) AS DECIMAL(5,1))          AS AvgAge,
    CAST(100.0 * AVG(CASE WHEN t.Chemo = 'Yes' THEN 1.0 ELSE 0 END) AS DECIMAL(5,2))  AS ChemoPct
FROM fact.Diagnosis AS f
JOIN dim.LeukemiaType  AS lt  ON lt.LeukemiaTypeKey = f.LeukemiaTypeKey
JOIN dim.SiteGroup     AS sg  ON sg.SiteGroupKey    = lt.SiteGroupKey
JOIN dim.Treatment     AS t   ON t.TreatmentKey     = f.TreatmentKey
WHERE f.RecordSource = 'SEER'
GROUP BY lt.SiteRecode2008;
GO

CREATE OR ALTER VIEW rpt.vw_ByLineage
AS
SELECT
    sg.LineageGroup                                                     AS Label,
    COUNT(*)                                                            AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead AS FLOAT)) AS DECIMAL(5,2))          AS MortalityPct
FROM fact.Diagnosis AS f
JOIN dim.LeukemiaType AS lt  ON lt.LeukemiaTypeKey = f.LeukemiaTypeKey
JOIN dim.SiteGroup    AS sg  ON sg.SiteGroupKey    = lt.SiteGroupKey
WHERE f.RecordSource = 'SEER'
GROUP BY sg.LineageGroup;
GO

CREATE OR ALTER VIEW rpt.vw_TypeByYear
AS
SELECT
    f.YearKey              AS DxYear,
    lt.SiteRecode2008      AS LeukemiaType,
    COUNT(*)               AS Cases
FROM fact.Diagnosis AS f
JOIN dim.LeukemiaType AS lt  ON lt.LeukemiaTypeKey = f.LeukemiaTypeKey
WHERE f.RecordSource = 'SEER'
GROUP BY f.YearKey, lt.SiteRecode2008;
GO

CREATE OR ALTER VIEW rpt.vw_AgeTypeHeatmap
AS
SELECT
    ag.BroadGroup,
    lt.SiteRecode2008      AS LeukemiaType,
    COUNT(*)               AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead AS FLOAT)) AS DECIMAL(5,2))  AS MortalityPct
FROM fact.Diagnosis AS f
JOIN dim.AgeGroup      AS ag  ON ag.AgeGroupKey     = f.AgeGroupKey
JOIN dim.LeukemiaType  AS lt  ON lt.LeukemiaTypeKey = f.LeukemiaTypeKey
WHERE f.RecordSource = 'SEER'
GROUP BY ag.BroadGroup, lt.SiteRecode2008;
GO

-- % of patients alive at 1 / 3 / 5 years (patients diagnosed up to 2018 only)
CREATE OR ALTER VIEW rpt.vw_SurvivalMilestones
AS
SELECT
    lt.SiteRecode2008      AS Label,
    CAST(100.0 * AVG(CASE WHEN f.SurvivalMonths >= 12 OR f.IsDead = 0 THEN 1.0 ELSE 0 END) AS DECIMAL(5,2))  AS Alive1Y,
    CAST(100.0 * AVG(CASE WHEN f.SurvivalMonths >= 36 OR f.IsDead = 0 THEN 1.0 ELSE 0 END) AS DECIMAL(5,2))  AS Alive3Y,
    CAST(100.0 * AVG(CASE WHEN f.SurvivalMonths >= 60 OR f.IsDead = 0 THEN 1.0 ELSE 0 END) AS DECIMAL(5,2))  AS Alive5Y,
    COUNT(*)               AS Cases
FROM fact.Diagnosis AS f
JOIN dim.LeukemiaType AS lt  ON lt.LeukemiaTypeKey = f.LeukemiaTypeKey
WHERE f.RecordSource = 'SEER'
  AND f.YearKey <= 2018
GROUP BY lt.SiteRecode2008;
GO


/* =====================================================================
   4.5  PATIENT CHARACTERISTICS
        every view returns: Label, SortOrder, Cases, MortalityPct,
                            CancerDeathPct, AvgSurvivalMonths
   ===================================================================== */

CREATE OR ALTER VIEW rpt.vw_ByAgeGroup
AS
SELECT
    ag.AgeGroup            AS Label,
    ag.SortOrder,
    COUNT(*)               AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead        AS FLOAT)) AS DECIMAL(5,2))  AS MortalityPct,
    CAST(100.0 * AVG(CAST(f.IsCancerDeath AS FLOAT)) AS DECIMAL(5,2))  AS CancerDeathPct,
    CAST(AVG(CAST(f.SurvivalMonths AS FLOAT)) AS DECIMAL(6,1))         AS AvgSurvivalMonths
FROM fact.Diagnosis AS f
JOIN dim.AgeGroup AS ag  ON ag.AgeGroupKey = f.AgeGroupKey
WHERE f.RecordSource = 'SEER'
GROUP BY ag.AgeGroup, ag.SortOrder;
GO

CREATE OR ALTER VIEW rpt.vw_BySex
AS
SELECT
    s.Sex                  AS Label,
    1                      AS SortOrder,
    COUNT(*)               AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead        AS FLOAT)) AS DECIMAL(5,2))  AS MortalityPct,
    CAST(100.0 * AVG(CAST(f.IsCancerDeath AS FLOAT)) AS DECIMAL(5,2))  AS CancerDeathPct,
    CAST(AVG(CAST(f.SurvivalMonths AS FLOAT)) AS DECIMAL(6,1))         AS AvgSurvivalMonths
FROM fact.Diagnosis AS f
JOIN dim.Patient  AS p  ON p.PatientKey = f.PatientKey
JOIN dim.Sex      AS s  ON s.SexKey     = p.SexKey
WHERE f.RecordSource = 'SEER'
GROUP BY s.Sex;
GO

CREATE OR ALTER VIEW rpt.vw_ByRace
AS
SELECT
    e.RaceOrigin           AS Label,
    1                      AS SortOrder,
    COUNT(*)               AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead        AS FLOAT)) AS DECIMAL(5,2))  AS MortalityPct,
    CAST(100.0 * AVG(CAST(f.IsCancerDeath AS FLOAT)) AS DECIMAL(5,2))  AS CancerDeathPct,
    CAST(AVG(CAST(f.SurvivalMonths AS FLOAT)) AS DECIMAL(6,1))         AS AvgSurvivalMonths
FROM fact.Diagnosis AS f
JOIN dim.Patient    AS p  ON p.PatientKey    = f.PatientKey
JOIN dim.Ethnicity  AS e  ON e.EthnicityKey  = p.EthnicityKey
WHERE f.RecordSource = 'SEER'
GROUP BY e.RaceOrigin;
GO

CREATE OR ALTER VIEW rpt.vw_ByMarital
AS
SELECT
    ms.MaritalStatus       AS Label,
    1                      AS SortOrder,
    COUNT(*)               AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead        AS FLOAT)) AS DECIMAL(5,2))  AS MortalityPct,
    CAST(100.0 * AVG(CAST(f.IsCancerDeath AS FLOAT)) AS DECIMAL(5,2))  AS CancerDeathPct,
    CAST(AVG(CAST(f.SurvivalMonths AS FLOAT)) AS DECIMAL(6,1))         AS AvgSurvivalMonths
FROM fact.Diagnosis AS f
JOIN dim.MaritalStatus AS ms  ON ms.MaritalKey = f.MaritalKey
WHERE f.RecordSource = 'SEER'
GROUP BY ms.MaritalStatus;
GO

CREATE OR ALTER VIEW rpt.vw_ByIncome
AS
SELECT
    inc.IncomeBand         AS Label,
    inc.SortOrder,
    COUNT(*)               AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead        AS FLOAT)) AS DECIMAL(5,2))  AS MortalityPct,
    CAST(100.0 * AVG(CAST(f.IsCancerDeath AS FLOAT)) AS DECIMAL(5,2))  AS CancerDeathPct,
    CAST(AVG(CAST(f.SurvivalMonths AS FLOAT)) AS DECIMAL(6,1))         AS AvgSurvivalMonths
FROM fact.Diagnosis AS f
JOIN dim.Income AS inc  ON inc.IncomeKey = f.IncomeKey
WHERE f.RecordSource = 'SEER'
GROUP BY inc.IncomeBand, inc.SortOrder;
GO

CREATE OR ALTER VIEW rpt.vw_ByRuralUrban
AS
SELECT
    ru.RuralUrban          AS Label,
    ru.SortOrder,
    COUNT(*)               AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead        AS FLOAT)) AS DECIMAL(5,2))  AS MortalityPct,
    CAST(100.0 * AVG(CAST(f.IsCancerDeath AS FLOAT)) AS DECIMAL(5,2))  AS CancerDeathPct,
    CAST(AVG(CAST(f.SurvivalMonths AS FLOAT)) AS DECIMAL(6,1))         AS AvgSurvivalMonths
FROM fact.Diagnosis AS f
JOIN dim.RuralUrban AS ru  ON ru.RuralUrbanKey = f.RuralUrbanKey
WHERE f.RecordSource = 'SEER'
GROUP BY ru.RuralUrban, ru.SortOrder;
GO


/* =====================================================================
   4.6  TREATMENT AND OUTCOMES
   ===================================================================== */

CREATE OR ALTER VIEW rpt.vw_ByReportingSource
AS
SELECT
    rs.ReportingSource     AS Label,
    1                      AS SortOrder,
    COUNT(*)               AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead        AS FLOAT)) AS DECIMAL(5,2))  AS MortalityPct,
    CAST(100.0 * AVG(CAST(f.IsCancerDeath AS FLOAT)) AS DECIMAL(5,2))  AS CancerDeathPct,
    CAST(AVG(CAST(f.SurvivalMonths AS FLOAT)) AS DECIMAL(6,1))         AS AvgSurvivalMonths
FROM fact.Diagnosis AS f
JOIN dim.ReportingSource AS rs  ON rs.SourceKey = f.SourceKey
WHERE f.RecordSource = 'SEER'
GROUP BY rs.ReportingSource;
GO

CREATE OR ALTER VIEW rpt.vw_ByRadiation
AS
SELECT
    t.Radiation            AS Label,
    1                      AS SortOrder,
    COUNT(*)               AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead        AS FLOAT)) AS DECIMAL(5,2))  AS MortalityPct,
    CAST(100.0 * AVG(CAST(f.IsCancerDeath AS FLOAT)) AS DECIMAL(5,2))  AS CancerDeathPct,
    CAST(AVG(CAST(f.SurvivalMonths AS FLOAT)) AS DECIMAL(6,1))         AS AvgSurvivalMonths
FROM fact.Diagnosis AS f
JOIN dim.Treatment AS t  ON t.TreatmentKey = f.TreatmentKey
WHERE f.RecordSource = 'SEER'
GROUP BY t.Radiation;
GO

CREATE OR ALTER VIEW rpt.vw_ByTimeToTreatment
AS
SELECT
    b.Bucket               AS Label,
    b.SortOrder,
    COUNT(*)               AS Cases,
    CAST(100.0 * AVG(CAST(b.IsDead        AS FLOAT)) AS DECIMAL(5,2))  AS MortalityPct,
    CAST(100.0 * AVG(CAST(b.IsCancerDeath AS FLOAT)) AS DECIMAL(5,2))  AS CancerDeathPct,
    CAST(AVG(CAST(b.SurvivalMonths AS FLOAT)) AS DECIMAL(6,1))         AS AvgSurvivalMonths
FROM
(
    SELECT
        f.IsDead,
        f.IsCancerDeath,
        f.SurvivalMonths,
        CASE
            WHEN f.DaysToTreatment IS NULL THEN 'Unknown / untreated'
            WHEN f.DaysToTreatment = 0     THEN 'Same day'
            WHEN f.DaysToTreatment <= 3    THEN '1-3 days'
            WHEN f.DaysToTreatment <= 7    THEN '4-7 days'
            WHEN f.DaysToTreatment <= 30   THEN '8-30 days'
            ELSE                                '>30 days'
        END AS Bucket,
        CASE
            WHEN f.DaysToTreatment IS NULL THEN 6
            WHEN f.DaysToTreatment = 0     THEN 1
            WHEN f.DaysToTreatment <= 3    THEN 2
            WHEN f.DaysToTreatment <= 7    THEN 3
            WHEN f.DaysToTreatment <= 30   THEN 4
            ELSE                                5
        END AS SortOrder
    FROM fact.Diagnosis AS f
    WHERE f.RecordSource = 'SEER'
) AS b
GROUP BY b.Bucket, b.SortOrder;
GO

CREATE OR ALTER VIEW rpt.vw_ByChemo
AS
SELECT
    lt.SiteRecode2008      AS LeukemiaType,
    t.Chemo,
    COUNT(*)               AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead AS FLOAT)) AS DECIMAL(5,2))   AS MortalityPct,
    CAST(AVG(CAST(f.SurvivalMonths AS FLOAT)) AS DECIMAL(6,1))   AS AvgSurvivalMonths
FROM fact.Diagnosis AS f
JOIN dim.LeukemiaType  AS lt  ON lt.LeukemiaTypeKey = f.LeukemiaTypeKey
JOIN dim.Treatment     AS t   ON t.TreatmentKey     = f.TreatmentKey
WHERE f.RecordSource = 'SEER'
GROUP BY lt.SiteRecode2008, t.Chemo;
GO

CREATE OR ALTER VIEW rpt.vw_TopCausesOfDeath
AS
SELECT TOP (12)
    o.CODSite              AS Label,
    COUNT(*)               AS Deaths
FROM fact.Diagnosis AS f
JOIN dim.Outcome AS o  ON o.OutcomeKey = f.OutcomeKey
WHERE f.RecordSource = 'SEER'
  AND f.IsDead = 1
GROUP BY o.CODSite
ORDER BY COUNT(*) DESC;
GO


/* =====================================================================
   4.7  WEB-APP PREDICTIONS (latest 5-year probability per prediction)
   ===================================================================== */

CREATE OR ALTER VIEW rpt.vw_WebAppPredictions
AS
SELECT
    pr.PredictionKey,
    pr.PredictedAt,
    p.PatientID,
    s.Sex,
    f.AgeYears,
    lt.SiteRecode2008      AS LeukemiaType,
    t.Chemo,
    pr.PredictedClass,
    pr.EstimatedSurvival,
    h.ProbabilityDeath     AS Prob5Y,
    pr.ModelName,
    pr.ModelVersion
FROM app.Prediction AS pr
JOIN fact.Diagnosis       AS f   ON f.DiagnosisKey     = pr.DiagnosisKey
JOIN dim.Patient          AS p   ON p.PatientKey       = f.PatientKey
JOIN dim.Sex              AS s   ON s.SexKey           = p.SexKey
JOIN dim.LeukemiaType     AS lt  ON lt.LeukemiaTypeKey = f.LeukemiaTypeKey
JOIN dim.Treatment        AS t   ON t.TreatmentKey     = f.TreatmentKey
LEFT JOIN app.PredictionHorizon AS h
       ON h.PredictionKey = pr.PredictionKey
      AND h.HorizonMonths = 60;
GO


-- quick test: should return one row with 290985 cases
SELECT * FROM rpt.vw_KPI_Overview;
GO
