# Entity-relationship diagram - LeukemiaDW

Star schema: one fact table (`fact.Diagnosis`), 16 dimension tables, 2 application tables.
Open `ERD.html` in a browser for a zoomable version. This block renders on any Markdown viewer that supports Mermaid.

```mermaid
erDiagram
  FACT_DIAGNOSIS ||--o{ APP_PREDICTION : "DiagnosisKey"
  APP_PREDICTION ||--o{ APP_PREDICTIONHORIZON : "PredictionKey"
  DIM_SITEGROUP ||--o{ DIM_LEUKEMIATYPE : "SiteGroupKey"
  DIM_ETHNICITY ||--o{ DIM_PATIENT : "EthnicityKey"
  DIM_RACE ||--o{ DIM_PATIENT : "RaceKey"
  DIM_SEX ||--o{ DIM_PATIENT : "SexKey"
  DIM_AGEGROUP ||--o{ FACT_DIAGNOSIS : "AgeGroupKey"
  DIM_COCSTATUS ||--o{ FACT_DIAGNOSIS : "CoCKey"
  DIM_DIAGNOSISYEAR ||--o{ FACT_DIAGNOSIS : "YearKey"
  DIM_DIAGNOSTICCONFIRMATION ||--o{ FACT_DIAGNOSIS : "DiagConfirmKey"
  DIM_INCOME ||--o{ FACT_DIAGNOSIS : "IncomeKey"
  DIM_LEUKEMIATYPE ||--o{ FACT_DIAGNOSIS : "LeukemiaTypeKey"
  DIM_MARITALSTATUS ||--o{ FACT_DIAGNOSIS : "MaritalKey"
  DIM_OUTCOME |o--o{ FACT_DIAGNOSIS : "OutcomeKey"
  DIM_PATIENT ||--o{ FACT_DIAGNOSIS : "PatientKey"
  DIM_REPORTINGSOURCE ||--o{ FACT_DIAGNOSIS : "SourceKey"
  DIM_RURALURBAN ||--o{ FACT_DIAGNOSIS : "RuralUrbanKey"
  DIM_TREATMENT ||--o{ FACT_DIAGNOSIS : "TreatmentKey"
  FACT_DIAGNOSIS {
    int DiagnosisKey PK
    int PatientKey FK
    smallint YearKey FK
    tinyint AgeGroupKey FK
    smallint LeukemiaTypeKey FK
    tinyint DiagConfirmKey FK
    smallint TreatmentKey FK
    smallint OutcomeKey FK
    tinyint MaritalKey FK
    tinyint SourceKey FK
    tinyint CoCKey FK
    tinyint IncomeKey FK
    tinyint RuralUrbanKey FK
    smallint AgeYears
    smallint SurvivalMonths
    smallint DaysToTreatment
    tinyint TumorCount
    bit IsDead
    bit IsCancerDeath
    nvarchar RecordSource
    datetime2 CreatedAt
  }
  DIM_AGEGROUP {
    tinyint AgeGroupKey PK
    nvarchar AgeGroup
    tinyint SortOrder
    nvarchar BroadGroup
  }
  DIM_COCSTATUS {
    tinyint CoCKey PK
    nvarchar CoCFlag
  }
  DIM_DIAGNOSISYEAR {
    smallint YearKey PK
    nvarchar Decade
    nvarchar Era
  }
  DIM_DIAGNOSTICCONFIRMATION {
    tinyint DiagConfirmKey PK
    nvarchar DiagConfirm
  }
  DIM_ETHNICITY {
    tinyint EthnicityKey PK
    nvarchar RaceOrigin
  }
  DIM_INCOME {
    tinyint IncomeKey PK
    nvarchar IncomeBand
    tinyint SortOrder
  }
  DIM_LEUKEMIATYPE {
    smallint LeukemiaTypeKey PK
    nvarchar HistCode
    nvarchar HistBehavior
    nvarchar SiteRecode2008
    nvarchar LymphoidRecode2021
    tinyint SiteGroupKey FK
  }
  DIM_MARITALSTATUS {
    tinyint MaritalKey PK
    nvarchar MaritalStatus
  }
  DIM_OUTCOME {
    smallint OutcomeKey PK
    nvarchar VitalStatus
    nvarchar CauseSpecificDeath
    nvarchar OtherCauseDeath
    nvarchar CODSite
  }
  DIM_PATIENT {
    int PatientKey PK
    nvarchar PatientID
    tinyint SexKey FK
    tinyint RaceKey FK
    tinyint EthnicityKey FK
  }
  DIM_RACE {
    tinyint RaceKey PK
    nvarchar RaceDetailed
    nvarchar RaceGroup4
    nvarchar RaceGroup3
  }
  DIM_REPORTINGSOURCE {
    tinyint SourceKey PK
    nvarchar ReportingSource
  }
  DIM_RURALURBAN {
    tinyint RuralUrbanKey PK
    nvarchar RuralUrban
    tinyint SortOrder
    bit IsMetro
  }
  DIM_SEX {
    tinyint SexKey PK
    nvarchar Sex
  }
  DIM_SITEGROUP {
    tinyint SiteGroupKey PK
    nvarchar SiteRecode2023
    nvarchar LineageGroup
  }
  DIM_TREATMENT {
    smallint TreatmentKey PK
    nvarchar Chemo
    nvarchar Radiation
    nvarchar NoSurgeryReason
    nvarchar SurgeryCode
  }
  APP_PREDICTION {
    int PredictionKey PK
    int DiagnosisKey FK
    nvarchar PredictedClass
    nvarchar EstimatedSurvival
    nvarchar ModelName
    nvarchar ModelVersion
    datetime2 PredictedAt
  }
  APP_PREDICTIONHORIZON {
    int PredictionKey PK
    smallint HorizonMonths PK
    decimal ProbabilityDeath
  }
```

Legend: `||` exactly one, `|o` zero or one, `o{` zero or many. PK = primary key, FK = foreign key.
