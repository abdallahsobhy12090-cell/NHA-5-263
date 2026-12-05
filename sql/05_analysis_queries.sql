/* =====================================================================
   STEP 5  -  ANALYSIS QUERIES
   ---------------------------------------------------------------------
   Each query answers one question. Run the whole file (15 result tabs)
   or select one query and press F5.
   ===================================================================== */

USE LeukemiaDW;
GO

SET NOCOUNT ON;
GO


/* ---------------------------------------------------------------------
   Q1.  Headline KPIs
   --------------------------------------------------------------------- */

SELECT *
FROM rpt.vw_KPI_Overview;
GO


/* ---------------------------------------------------------------------
   Q2.  Yearly trend with year-over-year change   (window function LAG)
   --------------------------------------------------------------------- */

SELECT
    DxYear,
    Cases,
    Cases - LAG(Cases) OVER (ORDER BY DxYear)  AS ChangeFromLastYear,
    CAST(
        100.0 * (Cases - LAG(Cases) OVER (ORDER BY DxYear))
              / NULLIF(LAG(Cases) OVER (ORDER BY DxYear), 0)
        AS DECIMAL(5,1)
    )                                          AS ChangePct
FROM rpt.vw_CasesByYear
ORDER BY DxYear;
GO


/* ---------------------------------------------------------------------
   Q3.  Which leukemia types are deadliest?   (RANK)
   --------------------------------------------------------------------- */

SELECT
    Label                                       AS LeukemiaType,
    Cases,
    MortalityPct,
    RANK() OVER (ORDER BY MortalityPct DESC)    AS DeathRank
FROM rpt.vw_ByLeukemiaType
ORDER BY DeathRank;
GO


/* ---------------------------------------------------------------------
   Q4.  Share of every leukemia type in all cases
   --------------------------------------------------------------------- */

SELECT
    Label                                                   AS LeukemiaType,
    Cases,
    CAST(100.0 * Cases / SUM(Cases) OVER () AS DECIMAL(5,2)) AS SharePct
FROM rpt.vw_ByLeukemiaType
ORDER BY Cases DESC;
GO


/* ---------------------------------------------------------------------
   Q5.  Median survival (months) per leukemia type   (PERCENTILE_CONT)
   --------------------------------------------------------------------- */

SELECT DISTINCT
    lt.SiteRecode2008                                                AS LeukemiaType,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY f.SurvivalMonths)
        OVER (PARTITION BY lt.SiteRecode2008)                        AS MedianSurvivalMonths
FROM fact.Diagnosis AS f
JOIN dim.LeukemiaType AS lt  ON lt.LeukemiaTypeKey = f.LeukemiaTypeKey
WHERE f.RecordSource = 'SEER'
  AND f.SurvivalMonths IS NOT NULL
ORDER BY MedianSurvivalMonths;
GO


/* ---------------------------------------------------------------------
   Q6.  Mortality by age group and sex
   --------------------------------------------------------------------- */

SELECT
    ag.AgeGroup,
    s.Sex,
    COUNT(*)                                                   AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead AS FLOAT)) AS DECIMAL(5,2)) AS MortalityPct
FROM fact.Diagnosis AS f
JOIN dim.AgeGroup AS ag  ON ag.AgeGroupKey = f.AgeGroupKey
JOIN dim.Patient  AS p   ON p.PatientKey   = f.PatientKey
JOIN dim.Sex      AS s   ON s.SexKey       = p.SexKey
WHERE f.RecordSource = 'SEER'
GROUP BY ag.AgeGroup, ag.SortOrder, s.Sex
ORDER BY ag.SortOrder, s.Sex;
GO


/* ---------------------------------------------------------------------
   Q7.  Chemotherapy vs no chemotherapy inside the same age band
        (comparing inside a band reduces the age bias)
   --------------------------------------------------------------------- */

SELECT
    ag.BroadGroup,
    t.Chemo,
    COUNT(*)                                                   AS Cases,
    CAST(100.0 * AVG(CAST(f.IsDead AS FLOAT)) AS DECIMAL(5,2)) AS MortalityPct
FROM fact.Diagnosis AS f
JOIN dim.AgeGroup  AS ag  ON ag.AgeGroupKey = f.AgeGroupKey
JOIN dim.Treatment AS t   ON t.TreatmentKey = f.TreatmentKey
WHERE f.RecordSource = 'SEER'
GROUP BY ag.BroadGroup, t.Chemo
ORDER BY ag.BroadGroup, t.Chemo;
GO


/* ---------------------------------------------------------------------
   Q8.  Income and mortality: difference from the average
   --------------------------------------------------------------------- */

SELECT
    Label                                           AS IncomeBand,
    Cases,
    MortalityPct,
    MortalityPct - AVG(MortalityPct) OVER ()        AS DifferenceFromAverage
FROM rpt.vw_ByIncome
WHERE Label NOT LIKE 'Unknown%'
ORDER BY SortOrder;
GO


/* ---------------------------------------------------------------------
   Q9.  Patients who have more than one leukemia record
   --------------------------------------------------------------------- */

SELECT
    p.PatientID,
    COUNT(*) AS TumourRecords
FROM fact.Diagnosis AS f
JOIN dim.Patient AS p  ON p.PatientKey = f.PatientKey
WHERE f.RecordSource = 'SEER'
GROUP BY p.PatientID
HAVING COUNT(*) > 1
ORDER BY TumourRecords DESC;
GO


/* ---------------------------------------------------------------------
   Q10.  Early deaths: died within one month, by leukemia type
   --------------------------------------------------------------------- */

SELECT
    lt.SiteRecode2008                                                           AS LeukemiaType,
    COUNT(*)                                                                    AS Cases,
    SUM(CASE WHEN f.IsDead = 1 AND f.SurvivalMonths <= 1 THEN 1 ELSE 0 END)     AS DiedWithin1Month,
    CAST(
        100.0 * AVG(CASE WHEN f.IsDead = 1 AND f.SurvivalMonths <= 1 THEN 1.0 ELSE 0 END)
        AS DECIMAL(5,2)
    )                                                                           AS EarlyDeathPct
FROM fact.Diagnosis AS f
JOIN dim.LeukemiaType AS lt  ON lt.LeukemiaTypeKey = f.LeukemiaTypeKey
WHERE f.RecordSource = 'SEER'
GROUP BY lt.SiteRecode2008
ORDER BY EarlyDeathPct DESC;
GO


/* ---------------------------------------------------------------------
   Q11.  Predictions saved by the web site (empty until someone uses it)
   --------------------------------------------------------------------- */

SELECT *
FROM rpt.vw_WebAppPredictions
ORDER BY PredictionKey DESC;
GO


/* ---------------------------------------------------------------------
   Q12.  Data-quality check: fact rows without a patient  (must be 0)
   --------------------------------------------------------------------- */

SELECT COUNT(*) AS OrphanRows
FROM fact.Diagnosis AS f
LEFT JOIN dim.Patient AS p  ON p.PatientKey = f.PatientKey
WHERE p.PatientKey IS NULL;
GO


/* ---------------------------------------------------------------------
   Q13.  Correct survival per leukemia type (Kaplan-Meier)
         Handles patients who are still alive (censored).
   --------------------------------------------------------------------- */

SELECT
    Label                 AS LeukemiaType,
    Patients,
    Survival1YPct,
    Survival3YPct,
    Survival5YPct,
    MedianSurvivalMonths  -- NULL: more than half are still alive at the end of follow-up
FROM rpt.vw_KM_Summary
ORDER BY Survival5YPct DESC;
GO


/* ---------------------------------------------------------------------
   Q14.  Survival curve points for the two most common types
   --------------------------------------------------------------------- */

SELECT
    Label,
    Months,
    NAtRisk,
    Deaths,
    Survival
FROM rpt.vw_KM_Curve
WHERE Label IN ('Chronic Lymphocytic Leukemia', 'Acute Myeloid Leukemia')
  AND Months IN (0, 6, 12, 24, 36, 48, 60, 120)
ORDER BY Label, Months;
GO


/* ---------------------------------------------------------------------
   Q15.  Why raw mortality by year is misleading
         MortalityPct drops for recent years only because follow-up is
         short (see AvgFollowUpMonths). Died5YPct is the fair comparison.
   --------------------------------------------------------------------- */

SELECT
    DxYear,
    Cases,
    MortalityPct,
    Died5YPct,
    AvgFollowUpMonths
FROM rpt.vw_CasesByYear
ORDER BY DxYear;
GO
