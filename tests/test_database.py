"""Checks on the SQL Server warehouse. Run:  python -m pytest tests -q
(the database must be built first: sql/01 ... sql/04)"""
import pytest

EXPECTED_DIMENSION_ROWS = {
    "dim.Sex": 2, "dim.AgeGroup": 20, "dim.DiagnosisYear": 24, "dim.LeukemiaType": 64, "dim.SiteGroup": 7,
    "dim.Ethnicity": 6, "dim.Race": 17, "dim.MaritalStatus": 7, "dim.Income": 17,
}


# ---------------------------------------------------------------- loading
def test_staging_has_every_csv_row(scalar):
    assert scalar("SELECT COUNT(*) FROM stg.cancer_raw") == 290985


def test_fact_has_one_row_per_staging_row(scalar):
    assert scalar("SELECT COUNT(*) FROM fact.Diagnosis WHERE RecordSource = 'SEER'") == 290985


def test_patient_count(scalar):
    assert scalar("SELECT COUNT(*) FROM dim.Patient WHERE PatientID NOT LIKE 'WEB%'") == 287965


@pytest.mark.parametrize("table, rows", EXPECTED_DIMENSION_ROWS.items())
def test_dimension_row_counts(scalar, table, rows):
    base = scalar(f"SELECT COUNT(*) FROM {table}")
    # the web site may add the current year to dim.DiagnosisYear
    assert base == rows or (table == "dim.DiagnosisYear" and base == rows + 1)


# ---------------------------------------------------------------- integrity
def test_all_foreign_keys_are_trusted(scalar):
    assert scalar("SELECT COUNT(*) FROM sys.foreign_keys WHERE is_not_trusted = 1 OR is_disabled = 1") == 0


def test_no_orphan_fact_rows(scalar):
    assert scalar("""SELECT COUNT(*) FROM fact.Diagnosis f
                     LEFT JOIN dim.Patient p ON p.PatientKey = f.PatientKey WHERE p.PatientKey IS NULL""") == 0


def test_staging_values_all_found_in_dimensions(scalar):
    """Each staging row must produce exactly one fact row (no lost or duplicated rows)."""
    assert scalar("SELECT COUNT(*) FROM fact.Diagnosis WHERE RecordSource='SEER'") == scalar("SELECT COUNT(*) FROM stg.cancer_raw")


def test_every_dimension_has_a_primary_key(scalar):
    assert scalar("""SELECT COUNT(*) FROM sys.tables t JOIN sys.schemas s ON s.schema_id = t.schema_id
                     WHERE s.name IN ('dim','fact','app')
                       AND NOT EXISTS (SELECT 1 FROM sys.indexes i WHERE i.object_id = t.object_id AND i.is_primary_key = 1)""") == 0


# ---------------------------------------------------------------- normalisation (functional dependencies in the raw data)
@pytest.mark.parametrize("determinant, dependent", [
    ("HistCode", "SiteRecode2008"), ("HistCode", "SiteRecode2023"), ("HistCode", "LymphoidRecode2021"), ("HistCode", "HistBehavior"),
    ("RaceDetailed", "RaceGroup4"), ("RaceDetailed", "RaceGroup3"), ("AgeSingle90", "AgeGroup"),
])
def test_functional_dependency_holds(scalar, determinant, dependent):
    """If this fails, the dimension that stores `dependent` next to `determinant` would be wrong."""
    assert scalar(f"SELECT COUNT(*) FROM (SELECT {determinant} FROM stg.cancer_raw GROUP BY {determinant} HAVING COUNT(DISTINCT {dependent}) > 1) x") == 0


def test_patient_attributes_are_constant_per_patient(scalar):
    assert scalar("""SELECT COUNT(*) FROM (SELECT PatientID FROM stg.cancer_raw GROUP BY PatientID
                     HAVING COUNT(DISTINCT Sex) > 1 OR COUNT(DISTINCT RaceDetailed) > 1 OR COUNT(DISTINCT RaceOrigin) > 1) x""") == 0


def test_lineage_depends_on_site_group_only(scalar):
    assert scalar("SELECT COUNT(*) FROM (SELECT SiteRecode2023 FROM dim.SiteGroup GROUP BY SiteRecode2023 HAVING COUNT(DISTINCT LineageGroup) > 1) x") == 0


# ---------------------------------------------------------------- data quality
def test_flags_agree_with_outcome(scalar):
    assert scalar("""SELECT COUNT(*) FROM fact.Diagnosis f JOIN dim.Outcome o ON o.OutcomeKey = f.OutcomeKey
                     WHERE CASE WHEN o.VitalStatus = 'Dead' THEN 1 ELSE 0 END <> f.IsDead""") == 0


def test_cancer_death_implies_death(scalar):
    assert scalar("SELECT COUNT(*) FROM fact.Diagnosis WHERE IsCancerDeath = 1 AND IsDead = 0") == 0


def test_measures_are_in_range(scalar):
    assert scalar("SELECT COUNT(*) FROM fact.Diagnosis WHERE SurvivalMonths < 0 OR AgeYears NOT BETWEEN 0 AND 120 OR TumorCount < 1 OR DaysToTreatment < 0") == 0


def test_web_rows_have_no_outcome(scalar):
    assert scalar("SELECT COUNT(*) FROM fact.Diagnosis WHERE RecordSource = 'WEBAPP' AND (OutcomeKey IS NOT NULL OR IsDead IS NOT NULL)") == 0


def test_columnstore_index_exists(scalar):
    assert scalar("SELECT COUNT(*) FROM sys.indexes WHERE name = 'NCCI_Diagnosis' AND type_desc = 'NONCLUSTERED COLUMNSTORE'") == 1


# ---------------------------------------------------------------- views
def test_kpi_view_ignores_web_rows(scalar):
    assert scalar("SELECT TotalCases FROM rpt.vw_KPI_Overview") == 290985


def test_kpi_values_are_sensible(db):
    row = db.cursor().execute("SELECT MortalityPct, CancerSpecificMortalityPct, KM_Survival5YPct, KM_MedianSurvivalMonths FROM rpt.vw_KPI_Overview").fetchone()
    mortality, cancer, km5, km_median = [float(v) for v in row]
    assert 57 <= mortality <= 59
    assert cancer < mortality
    assert 45 <= km5 <= 56
    assert 55 <= km_median <= 75


def test_every_dashboard_view_returns_rows(db):
    views = [r[0] for r in db.cursor().execute("SELECT name FROM sys.views WHERE schema_id = SCHEMA_ID('rpt') AND name NOT IN ('vw_WebAppPredictions','vw_DiagnosisFlat','vw_Seer')")]
    assert len(views) >= 19
    for view in views:
        assert db.cursor().execute(f"SELECT COUNT(*) FROM rpt.{view}").fetchone()[0] > 0, view


# ---------------------------------------------------------------- Kaplan-Meier
def test_km_curves_never_go_up(scalar):
    assert scalar("""SELECT COUNT(*) FROM (SELECT Survival, LAG(Survival) OVER (PARTITION BY Label ORDER BY Months) AS Previous
                     FROM rpt.vw_KM_Curve) x WHERE Survival > Previous""") == 0


def test_km_probabilities_are_between_0_and_1(scalar):
    assert scalar("SELECT COUNT(*) FROM rpt.vw_KM_Curve WHERE Survival < 0 OR Survival > 1") == 0


def test_km_survival_declines_with_time(db):
    row = db.cursor().execute("SELECT Survival1YPct, Survival3YPct, Survival5YPct FROM rpt.vw_KM_Summary WHERE Label = 'All leukemia'").fetchone()
    one, three, five = [float(v) for v in row]
    assert one > three > five


def test_acute_leukemia_is_deadlier_than_chronic(db):
    five = dict(db.cursor().execute("SELECT Label, Survival5YPct FROM rpt.vw_KM_Summary"))
    assert float(five["Chronic Lymphocytic Leukemia"]) > float(five["Acute Myeloid Leukemia"]) + 30


def test_raw_mortality_by_year_is_biased_but_5y_death_share_is_stable(db):
    rows = {r[0]: (float(r[1]), None if r[2] is None else float(r[2])) for r in db.cursor().execute("SELECT DxYear, MortalityPct, Died5YPct FROM rpt.vw_CasesByYear")}
    assert rows[2023][0] < rows[2005][0] - 30          # raw % dead collapses because of short follow-up
    assert rows[2023][1] is None                       # the fair measure is not shown for years without 5 years of follow-up
    assert abs(rows[2012][1] - rows[2005][1]) < 8      # and it stays in a narrow band


# ---------------------------------------------------------------- data dictionary
def test_every_column_has_a_description(scalar):
    """Needs sql/06_data_dictionary.sql to have been run."""
    missing = scalar("""SELECT COUNT(*) FROM sys.columns c JOIN sys.tables t ON t.object_id = c.object_id JOIN sys.schemas s ON s.schema_id = t.schema_id
                        WHERE s.name IN ('stg','dim','fact','app')
                          AND NOT EXISTS (SELECT 1 FROM sys.extended_properties ep WHERE ep.class = 1 AND ep.major_id = c.object_id
                                          AND ep.minor_id = c.column_id AND ep.name = 'MS_Description')""")
    assert missing == 0
