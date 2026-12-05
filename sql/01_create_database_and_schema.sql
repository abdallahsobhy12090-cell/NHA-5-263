/* =====================================================================
   STEP 1  -  CREATE DATABASE AND SCHEMA
   ---------------------------------------------------------------------
   Run this file while connected to the [master] database.
   WARNING: it DROPS LeukemiaDW if it already exists, then rebuilds it.

   Layers
     stg   : raw CSV copy (everything is text)
     dim   : dimension tables (small lookup tables, 3NF-style)
     fact  : fact table (one row per diagnosed tumour)
     app   : data written by the web site (predictions)
     rpt   : views used by the dashboards (created in step 4)
   ===================================================================== */

USE master;
GO

IF DB_ID('LeukemiaDW') IS NOT NULL
BEGIN
    ALTER DATABASE LeukemiaDW SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE LeukemiaDW;
END;
GO

CREATE DATABASE LeukemiaDW;
GO

USE LeukemiaDW;
GO

CREATE SCHEMA stg;
GO
CREATE SCHEMA dim;
GO
CREATE SCHEMA fact;
GO
CREATE SCHEMA app;
GO
CREATE SCHEMA rpt;
GO


/* =====================================================================
   STAGING  -  raw copy of the CSV file, every column is text
   ===================================================================== */

CREATE TABLE stg.cancer_raw
(
    AgeGroup            NVARCHAR(50),
    Sex                 NVARCHAR(20),
    DxYear              NVARCHAR(10),
    RaceGroup4          NVARCHAR(100),
    SiteRecode2008      NVARCHAR(100),
    HistCode            NVARCHAR(10),
    SiteRecode2023      NVARCHAR(150),
    LymphoidRecode2021  NVARCHAR(150),
    HistBehavior        NVARCHAR(250),
    DiagConfirm         NVARCHAR(150),
    Chemo               NVARCHAR(30),
    Radiation           NVARCHAR(100),
    NoSurgeryReason     NVARCHAR(150),
    SurgeryCode         NVARCHAR(20),
    SurvivalMonths      NVARCHAR(20),
    VitalStatus         NVARCHAR(20),
    CauseSpecificDeath  NVARCHAR(100),
    OtherCauseDeath     NVARCHAR(100),
    CODSite             NVARCHAR(150),
    AgeRecodeInfant     NVARCHAR(50),
    RaceGroup3          NVARCHAR(100),
    AgeSingle85         NVARCHAR(30),
    AgeSingle90         NVARCHAR(30),
    RaceDetailed        NVARCHAR(100),
    ReportingSource     NVARCHAR(150),
    MaritalStatus       NVARCHAR(100),
    CoCFlag             NVARCHAR(100),
    PatientID           NVARCHAR(20),
    Income              NVARCHAR(60),
    RuralUrban          NVARCHAR(150),
    RaceOrigin          NVARCHAR(100),
    TimeToTreatment     NVARCHAR(40),
    TumorCount          NVARCHAR(10)
);
GO


/* =====================================================================
   DIMENSIONS  -  independent lookup tables
   Design notes
     * Every attribute depends only on the key of its own table (3NF).
     * dim.Treatment and dim.Outcome are JUNK dimensions on purpose:
       several low-cardinality flags that always travel together are kept in
       one small table (standard star-schema practice), not split further.
   ===================================================================== */

CREATE TABLE dim.Sex
(
    SexKey  TINYINT       IDENTITY  PRIMARY KEY,
    Sex     NVARCHAR(20)  NOT NULL  UNIQUE
);

CREATE TABLE dim.Race
(
    RaceKey       TINYINT        IDENTITY  PRIMARY KEY,
    RaceDetailed  NVARCHAR(100)  NOT NULL  UNIQUE,
    RaceGroup4    NVARCHAR(100)  NOT NULL,
    RaceGroup3    NVARCHAR(100)  NOT NULL
);

CREATE TABLE dim.Ethnicity
(
    EthnicityKey  TINYINT        IDENTITY  PRIMARY KEY,
    RaceOrigin    NVARCHAR(100)  NOT NULL  UNIQUE
);

CREATE TABLE dim.AgeGroup
(
    AgeGroupKey  TINYINT       IDENTITY  PRIMARY KEY,
    AgeGroup     NVARCHAR(50)  NOT NULL  UNIQUE,
    SortOrder    TINYINT       NOT NULL,
    BroadGroup   NVARCHAR(30)  NOT NULL
);

CREATE TABLE dim.DiagnosisYear
(
    YearKey  SMALLINT      PRIMARY KEY,
    Decade   NVARCHAR(10)  NOT NULL,
    Era      NVARCHAR(30)  NOT NULL
);

CREATE TABLE dim.SiteGroup
(
    SiteGroupKey    TINYINT        IDENTITY  PRIMARY KEY,
    SiteRecode2023  NVARCHAR(150)  NOT NULL  UNIQUE,
    LineageGroup    NVARCHAR(20)   NOT NULL        -- Lymphoid / Myeloid / Other, depends only on SiteRecode2023
);

CREATE TABLE dim.LeukemiaType
(
    LeukemiaTypeKey     SMALLINT       IDENTITY  PRIMARY KEY,
    HistCode            NVARCHAR(10)   NOT NULL  UNIQUE,
    HistBehavior        NVARCHAR(250)  NOT NULL,
    SiteRecode2008      NVARCHAR(100)  NOT NULL,
    LymphoidRecode2021  NVARCHAR(150)  NOT NULL,
    SiteGroupKey        TINYINT        NOT NULL  REFERENCES dim.SiteGroup (SiteGroupKey)
);

CREATE TABLE dim.DiagnosticConfirmation
(
    DiagConfirmKey  TINYINT        IDENTITY  PRIMARY KEY,
    DiagConfirm     NVARCHAR(150)  NOT NULL  UNIQUE
);

CREATE TABLE dim.Treatment
(
    TreatmentKey     SMALLINT       IDENTITY  PRIMARY KEY,
    Chemo            NVARCHAR(30)   NOT NULL,
    Radiation        NVARCHAR(100)  NOT NULL,
    NoSurgeryReason  NVARCHAR(150)  NOT NULL,
    SurgeryCode      NVARCHAR(20)   NOT NULL,

    CONSTRAINT UQ_Treatment UNIQUE (Chemo, Radiation, NoSurgeryReason, SurgeryCode)
);

CREATE TABLE dim.Outcome
(
    OutcomeKey          SMALLINT       IDENTITY  PRIMARY KEY,
    VitalStatus         NVARCHAR(20)   NOT NULL,
    CauseSpecificDeath  NVARCHAR(100)  NOT NULL,
    OtherCauseDeath     NVARCHAR(100)  NOT NULL,
    CODSite             NVARCHAR(150)  NOT NULL,

    CONSTRAINT UQ_Outcome UNIQUE (VitalStatus, CauseSpecificDeath, OtherCauseDeath, CODSite)
);

CREATE TABLE dim.MaritalStatus
(
    MaritalKey     TINYINT        IDENTITY  PRIMARY KEY,
    MaritalStatus  NVARCHAR(100)  NOT NULL  UNIQUE
);

CREATE TABLE dim.ReportingSource
(
    SourceKey        TINYINT        IDENTITY  PRIMARY KEY,
    ReportingSource  NVARCHAR(150)  NOT NULL  UNIQUE
);

CREATE TABLE dim.CoCStatus
(
    CoCKey   TINYINT        IDENTITY  PRIMARY KEY,
    CoCFlag  NVARCHAR(100)  NOT NULL  UNIQUE
);

CREATE TABLE dim.Income
(
    IncomeKey   TINYINT       IDENTITY  PRIMARY KEY,
    IncomeBand  NVARCHAR(60)  NOT NULL  UNIQUE,
    SortOrder   TINYINT       NOT NULL
);

CREATE TABLE dim.RuralUrban
(
    RuralUrbanKey  TINYINT        IDENTITY  PRIMARY KEY,
    RuralUrban     NVARCHAR(150)  NOT NULL  UNIQUE,
    SortOrder      TINYINT        NOT NULL,
    IsMetro        BIT            NULL
);
GO


/* =====================================================================
   DIMENSION that depends on other dimensions: one row per real patient
   ===================================================================== */

CREATE TABLE dim.Patient
(
    PatientKey    INT           IDENTITY  PRIMARY KEY,
    PatientID     NVARCHAR(20)  NOT NULL  UNIQUE,
    SexKey        TINYINT       NOT NULL  REFERENCES dim.Sex (SexKey),
    RaceKey       TINYINT       NOT NULL  REFERENCES dim.Race (RaceKey),
    EthnicityKey  TINYINT       NOT NULL  REFERENCES dim.Ethnicity (EthnicityKey)
);
GO


/* =====================================================================
   FACT  -  one row per diagnosed tumour
   ===================================================================== */

CREATE TABLE fact.Diagnosis
(
    DiagnosisKey     INT       IDENTITY  PRIMARY KEY,

    -- foreign keys to the dimensions
    PatientKey       INT       NOT NULL  REFERENCES dim.Patient (PatientKey),
    YearKey          SMALLINT  NOT NULL  REFERENCES dim.DiagnosisYear (YearKey),
    AgeGroupKey      TINYINT   NOT NULL  REFERENCES dim.AgeGroup (AgeGroupKey),
    LeukemiaTypeKey  SMALLINT  NOT NULL  REFERENCES dim.LeukemiaType (LeukemiaTypeKey),
    DiagConfirmKey   TINYINT   NOT NULL  REFERENCES dim.DiagnosticConfirmation (DiagConfirmKey),
    TreatmentKey     SMALLINT  NOT NULL  REFERENCES dim.Treatment (TreatmentKey),
    OutcomeKey       SMALLINT  NULL      REFERENCES dim.Outcome (OutcomeKey),   -- NULL for web-app patients
    MaritalKey       TINYINT   NOT NULL  REFERENCES dim.MaritalStatus (MaritalKey),
    SourceKey        TINYINT   NOT NULL  REFERENCES dim.ReportingSource (SourceKey),
    CoCKey           TINYINT   NOT NULL  REFERENCES dim.CoCStatus (CoCKey),
    IncomeKey        TINYINT   NOT NULL  REFERENCES dim.Income (IncomeKey),
    RuralUrbanKey    TINYINT   NOT NULL  REFERENCES dim.RuralUrban (RuralUrbanKey),

    -- measures
    AgeYears         SMALLINT  NULL,
    SurvivalMonths   SMALLINT  NULL,
    DaysToTreatment  SMALLINT  NULL,
    TumorCount       TINYINT   NOT NULL,
    IsDead           BIT       NULL,
    IsCancerDeath    BIT       NULL,

    -- bookkeeping
    RecordSource     NVARCHAR(10)  NOT NULL  DEFAULT 'SEER',      -- SEER or WEBAPP
    CreatedAt        DATETIME2     NOT NULL  DEFAULT SYSDATETIME()
);
GO


/* =====================================================================
   APP TABLES  -  written by the web site
   ===================================================================== */

CREATE TABLE app.Prediction
(
    PredictionKey      INT            IDENTITY  PRIMARY KEY,
    DiagnosisKey       INT            NOT NULL  REFERENCES fact.Diagnosis (DiagnosisKey),
    PredictedClass     NVARCHAR(20)   NOT NULL,   -- High risk / Low risk (5-year)
    EstimatedSurvival  NVARCHAR(60)   NOT NULL,   -- e.g. Likely death within 12 months
    ModelName          NVARCHAR(60)   NOT NULL,
    ModelVersion       NVARCHAR(30)   NOT NULL,
    PredictedAt        DATETIME2      NOT NULL  DEFAULT SYSDATETIME()
);

CREATE TABLE app.PredictionHorizon
(
    PredictionKey     INT           NOT NULL  REFERENCES app.Prediction (PredictionKey),
    HorizonMonths     SMALLINT      NOT NULL,
    ProbabilityDeath  DECIMAL(6,5)  NOT NULL,

    CONSTRAINT PK_PredictionHorizon PRIMARY KEY (PredictionKey, HorizonMonths)
);
GO
