"""Checks on the trained models. Run:  python -m pytest tests -q
(train the models first: ml/train.ipynb)"""
import json
from pathlib import Path

import joblib
import pandas as pd
import pytest

ROOT = Path(__file__).resolve().parent.parent
HORIZONS = [1, 6, 12, 24, 36, 60]


@pytest.fixture(scope="module")
def models():
    return joblib.load(ROOT / "ml" / "models.joblib")


@pytest.fixture(scope="module")
def metrics():
    return json.load(open(ROOT / "ml" / "metrics.json"))["horizons"]


def patient(**changes):
    row = dict(Sex="Male", RaceGroup4="White", RaceOrigin="Non-Hispanic White", LeukemiaType="Acute Myeloid Leukemia",
               DiagConfirm="Positive histology", Chemo="No/Unknown", Radiation="None/Unknown", MaritalStatus="Married (including common law)",
               IncomeBand="$75,000 - $79,999", RuralUrban="Counties in metropolitan areas ge 1 million pop", AgeYears=60, TumorCount=1)
    row.update(changes)
    return pd.DataFrame([row])


# ---------------------------------------------------------------- the saved files
def test_one_model_per_horizon(models):
    assert sorted(models) == HORIZONS


def test_metrics_exist_for_every_horizon(metrics):
    assert sorted(int(h) for h in metrics) == HORIZONS


# ---------------------------------------------------------------- no over-fitting, real signal
@pytest.mark.parametrize("horizon", HORIZONS)
def test_train_and_test_accuracy_are_close(metrics, horizon):
    m = metrics[str(horizon)]
    assert m["train_accuracy"] - m["test_accuracy"] < 0.02, "gap this large would mean over-fitting"
    assert m["test_accuracy"] > 0.75, "under-fitting"


@pytest.mark.parametrize("horizon", HORIZONS)
def test_cross_validation_matches_test(metrics, horizon):
    m = metrics[str(horizon)]
    assert abs(m["cv_accuracy"] - m["test_accuracy"]) < 0.01
    assert m["cv_std"] < 0.005


@pytest.mark.parametrize("horizon", HORIZONS)
def test_auc_is_good(metrics, horizon):
    assert metrics[str(horizon)]["auc"] > 0.85


@pytest.mark.parametrize("horizon", [6, 12, 24, 36, 60])
def test_model_beats_the_trivial_guess(metrics, horizon):
    m = metrics[str(horizon)]
    assert m["test_accuracy"] > m["majority_baseline"] + 0.03


def test_one_month_accuracy_is_not_a_real_improvement(metrics):
    """Documents why the 1-month 'accuracy above 90 %' must not be advertised."""
    m = metrics["1"]
    assert m["test_accuracy"] - m["majority_baseline"] < 0.02
    assert m["balanced_accuracy"] < 0.70


# ---------------------------------------------------------------- behaviour
def test_probabilities_are_valid(models):
    for model in models.values():
        p = model.predict_proba(patient())[0, 1]
        assert 0 <= p <= 1


def test_older_untreated_aml_is_riskier_than_child_all_on_chemo(models):
    high = models[60].predict_proba(patient(AgeYears=80))[0, 1]
    low = models[60].predict_proba(patient(AgeYears=6, LeukemiaType="Acute Lymphocytic Leukemia", Chemo="Yes", MaritalStatus="Single (never married)"))[0, 1]
    assert high > 0.9 and low < 0.2


def test_risk_grows_with_age(models):
    risks = [models[60].predict_proba(patient(AgeYears=a, LeukemiaType="Chronic Lymphocytic Leukemia"))[0, 1] for a in (40, 60, 80)]
    assert risks[0] < risks[1] < risks[2]


def test_longer_horizon_means_higher_death_probability(models):
    p = {h: models[h].predict_proba(patient(AgeYears=70))[0, 1] for h in HORIZONS}
    assert p[1] < p[6] < p[12] < p[24] < p[60]


def test_unknown_category_does_not_crash(models):
    assert 0 <= models[60].predict_proba(patient(RaceOrigin="a value the model has never seen"))[0, 1] <= 1


# ---------------------------------------------------------------- the 20 test patients
def estimate(probabilities):
    """Same rule as the site: first horizon where the probability reaches 50 %."""
    ordered = [probabilities[h] for h in HORIZONS]
    for i in range(1, len(ordered)):                       # keep the curve non-decreasing
        ordered[i] = max(ordered[i], ordered[i - 1])
    first = next((h for h, p in zip(HORIZONS, ordered) if p >= 0.5), None)
    if first is None:
        return "Likely to survive beyond 5 years"
    if first < 12:
        return f"Likely death within {first} month" + ("" if first == 1 else "s")
    return f"Likely death within {first // 12} year" + ("" if first // 12 == 1 else "s")


def test_the_20_test_patients_still_give_the_expected_estimates(models):
    cases = json.load(open(ROOT / "app" / "testcases.json", encoding="utf-8"))
    assert len(cases) == 20
    race_group = {"White": "White", "Black": "Black", "Chinese": "Asian or Pacific Islander"}
    for case in cases:
        i = case["input"]
        x = patient(Sex=i["sex"], RaceGroup4=race_group.get(i["race"], "White"), RaceOrigin=i["ethnicity"], LeukemiaType=i["type"], DiagConfirm=i["confirm"],
                    Chemo=i["chemo"], Radiation=i["radiation"], MaritalStatus=i["marital"], IncomeBand=i["income"], RuralUrban=i["rural"],
                    AgeYears=i["age"], TumorCount=i["tumors"])
        got = estimate({h: models[h].predict_proba(x)[0, 1] for h in HORIZONS})
        assert got == case["expected"]["estimate"], case["title"]


def test_the_20_test_patients_cover_every_kind_of_result():
    cases = json.load(open(ROOT / "app" / "testcases.json", encoding="utf-8"))
    assert len({c["expected"]["estimate"] for c in cases}) >= 6
