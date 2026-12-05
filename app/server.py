"""Leukemia analytics site: Flask API (SQL Server) + static dashboards + ML prediction that is stored in the warehouse."""
import datetime, decimal, json, os, re, threading, uuid
from pathlib import Path
import joblib, pandas as pd, pyodbc
from flask import Flask, jsonify, request, send_from_directory

ROOT = Path(__file__).resolve().parent.parent
DB_SERVER = os.environ.get("DB_SERVER", "localhost")      # set DB_SERVER=localhost\SQLEXPRESS to use Express
CONN = f"DRIVER={{ODBC Driver 18 for SQL Server}};SERVER={DB_SERVER};DATABASE=LeukemiaDW;Trusted_Connection=yes;TrustServerCertificate=yes"
MODELS = joblib.load(ROOT / "ml" / "models.joblib")   # {horizon_months: fitted pipeline}
METRICS = json.load(open(ROOT / "ml" / "metrics.json"))
MODEL_NAME, MODEL_VERSION = "HistGradientBoosting-multi-horizon", "2.0"
app = Flask(__name__, static_folder="static", static_url_path="")


def db():
    return pyodbc.connect(CONN)


def rows(sql, *params):
    with db() as c:
        cur = c.cursor()
        cur.execute(sql, *params)
        cols = [d[0] for d in cur.description]
        return [{k: (float(v) if isinstance(v, decimal.Decimal) else v.isoformat() if isinstance(v, (datetime.datetime, datetime.date)) else v)
                 for k, v in zip(cols, r)} for r in cur.fetchall()]


# ---------------- dashboards (cached: historical data is static) ----------------
VIEWS = {  # endpoint name -> (view, order by)
    "kpi": ("rpt.vw_KPI_Overview", ""), "by_year": ("rpt.vw_CasesByYear", "DxYear"),
    "by_type": ("rpt.vw_ByLeukemiaType", "Cases DESC"), "type_by_year": ("rpt.vw_TypeByYear", "DxYear"),
    "milestones": ("rpt.vw_SurvivalMilestones", "Alive5Y"), "age_type": ("rpt.vw_AgeTypeHeatmap", "BroadGroup"),
    "by_age": ("rpt.vw_ByAgeGroup", "SortOrder"), "by_sex": ("rpt.vw_BySex", "Label"), "by_race": ("rpt.vw_ByRace", "Cases DESC"),
    "by_marital": ("rpt.vw_ByMarital", "Cases DESC"), "by_income": ("rpt.vw_ByIncome", "SortOrder"),
    "by_rural": ("rpt.vw_ByRuralUrban", "SortOrder"), "by_source": ("rpt.vw_ByReportingSource", "Cases DESC"),
    "by_radiation": ("rpt.vw_ByRadiation", "Cases DESC"), "by_ttt": ("rpt.vw_ByTimeToTreatment", "SortOrder"),
    "by_chemo": ("rpt.vw_ByChemo", "LeukemiaType"), "by_lineage": ("rpt.vw_ByLineage", "Cases DESC"), "causes": ("rpt.vw_TopCausesOfDeath", "Deaths DESC"),
}
_cache, _lock = {}, threading.Lock()


@app.get("/api/dash/<name>")
def dash(name):
    if name not in VIEWS:
        return jsonify(error="unknown dashboard dataset"), 404
    with _lock:
        if name not in _cache:
            view, order = VIEWS[name]
            _cache[name] = rows(f"SELECT * FROM {view}" + (f" ORDER BY {order}" if order else ""))
    return jsonify(_cache[name])


# ---------------- prediction form ----------------
def lookups():
    """Dropdown options + key maps, read from the dimension tables."""
    conn = db()
    q = lambda s: [list(r) for r in conn.cursor().execute(s).fetchall()]
    L = {}
    L["sex"] = q("SELECT SexKey, Sex FROM dim.Sex ORDER BY 2")
    L["race"] = q("SELECT RaceKey, RaceDetailed, RaceGroup4 FROM dim.Race ORDER BY 2")
    L["ethnicity"] = q("SELECT EthnicityKey, RaceOrigin FROM dim.Ethnicity ORDER BY 2")
    # one representative LeukemiaTypeKey (most frequent histology) per leukemia type
    L["type"] = q("""SELECT SiteRecode2008, LeukemiaTypeKey FROM (
                       SELECT l.SiteRecode2008, l.LeukemiaTypeKey,
                              ROW_NUMBER() OVER (PARTITION BY l.SiteRecode2008 ORDER BY COUNT(*) DESC) rn
                       FROM fact.Diagnosis d JOIN dim.LeukemiaType l ON l.LeukemiaTypeKey = d.LeukemiaTypeKey
                       GROUP BY l.SiteRecode2008, l.LeukemiaTypeKey) x WHERE rn = 1 ORDER BY 1""")
    L["confirm"] = q("SELECT DiagConfirmKey, DiagConfirm FROM dim.DiagnosticConfirmation ORDER BY 2")
    L["marital"] = q("SELECT MaritalKey, MaritalStatus FROM dim.MaritalStatus ORDER BY 2")
    L["income"] = q("SELECT IncomeKey, IncomeBand FROM dim.Income ORDER BY SortOrder")
    L["rural"] = q("SELECT RuralUrbanKey, RuralUrban FROM dim.RuralUrban ORDER BY SortOrder")
    L["agegroups"] = q("SELECT AgeGroupKey, AgeGroup FROM dim.AgeGroup ORDER BY SortOrder")
    L["radiation"] = [r[0] for r in q("SELECT DISTINCT Radiation FROM dim.Treatment ORDER BY 1")]
    conn.close()
    return L


LOOK = lookups()


def age_group_key(age):
    for key, label in LOOK["agegroups"]:
        nums = [int(n) for n in re.findall(r"\d+", label)]
        if "+" in label and age >= nums[0]:
            return key
        if len(nums) == 2 and nums[0] <= age <= nums[1]:
            return key
        if len(nums) == 1 and "+" not in label and age == nums[0]:
            return key


def describe(first):
    """Text for the first horizon (in months) where the death probability reaches 50 %."""
    if first is None:
        return "Likely to survive beyond 5 years"
    if first < 12:
        return f"Likely death within {first} month" + ("" if first == 1 else "s")
    years = first // 12
    return f"Likely death within {years} year" + ("" if years == 1 else "s")


@app.get("/api/options")
def options():
    return jsonify(sex=[r[1] for r in LOOK["sex"]], race=[r[1] for r in LOOK["race"]], ethnicity=[r[1] for r in LOOK["ethnicity"]],
                   type=[r[0] for r in LOOK["type"]], confirm=[r[1] for r in LOOK["confirm"]], marital=[r[1] for r in LOOK["marital"]],
                   income=[r[1] for r in LOOK["income"]], rural=[r[1] for r in LOOK["rural"]], radiation=LOOK["radiation"])


@app.get("/api/model")
def model_info():
    return jsonify(METRICS | {"model": MODEL_NAME, "version": MODEL_VERSION})


def pick(table, col, value, label):
    for r in LOOK[table]:
        if r[col] == value:
            return r
    raise ValueError(f"invalid {label}: {value!r}")


@app.post("/api/predict")
def predict():
    d = request.get_json(force=True)
    try:
        age, tumors = int(d["age"]), int(d.get("tumors", 1))
        if not 0 <= age <= 120:
            raise ValueError("age must be 0-120")
        if not 1 <= tumors <= 20:
            raise ValueError("tumor count must be 1-20")
        sex, race, eth = pick("sex", 1, d["sex"], "sex"), pick("race", 1, d["race"], "race"), pick("ethnicity", 1, d["ethnicity"], "ethnicity")
        typ, conf = pick("type", 0, d["type"], "leukemia type"), pick("confirm", 1, d["confirm"], "confirmation")
        mar, inc, rur = pick("marital", 1, d["marital"], "marital status"), pick("income", 1, d["income"], "income"), pick("rural", 1, d["rural"], "residence")
        chemo, rad = d["chemo"], d["radiation"]
        if chemo not in ("Yes", "No/Unknown") or rad not in LOOK["radiation"]:
            raise ValueError("invalid treatment")
    except (KeyError, ValueError, TypeError) as e:
        return jsonify(error=str(e)), 400

    # 1) model prediction
    x = pd.DataFrame([dict(Sex=sex[1], RaceGroup4=race[2], RaceOrigin=eth[1], LeukemiaType=typ[0], DiagConfirm=conf[1], Chemo=chemo,
                           Radiation=rad, MaritalStatus=mar[1], IncomeBand=inc[1], RuralUrban=rur[1], AgeYears=age, TumorCount=tumors)])
    probs = {h: float(m.predict_proba(x)[0, 1]) for h, m in MODELS.items()}          # P(death within h months)
    for h in sorted(probs)[1:]:                                                       # keep curve monotonic
        probs[h] = max(probs[h], probs[h - 1] if h - 1 in probs else 0)
    hs = sorted(probs)
    for prev, cur in zip(hs, hs[1:]):
        probs[cur] = max(probs[cur], probs[prev])
    p = probs[60]
    label = "High risk" if p >= 0.5 else "Low risk"
    first = next((h for h in hs if probs[h] >= 0.5), None)
    est = describe(first)

    if d.get("save") is False:      # "test only" mode: answer without writing to the database
        return jsonify(probability=p, risk=label, estimate=est, horizons={str(h): v for h, v in probs.items()}, saved=False)

    # 2) store everything in the right tables (single transaction)
    with db() as c:
        cur = c.cursor()
        cur.execute("SELECT TreatmentKey FROM dim.Treatment WHERE Chemo=? AND Radiation=? AND NoSurgeryReason='Not recommended' AND SurgeryCode='98'", chemo, rad)
        t = cur.fetchone()
        if not t:  # new combination -> new dimension member
            cur.execute("INSERT dim.Treatment(Chemo,Radiation,NoSurgeryReason,SurgeryCode) OUTPUT inserted.TreatmentKey VALUES (?,?,'Not recommended','98')", chemo, rad)
            t = cur.fetchone()
        year = datetime.date.today().year
        cur.execute("IF NOT EXISTS (SELECT 1 FROM dim.DiagnosisYear WHERE YearKey=?) INSERT dim.DiagnosisYear VALUES (?,?,'Recent (2016+)')", year, year, f"{year // 10 * 10}s")
        pid = "WEB" + uuid.uuid4().hex[:12].upper()
        cur.execute("INSERT dim.Patient(PatientID,SexKey,RaceKey,EthnicityKey) OUTPUT inserted.PatientKey VALUES (?,?,?,?)", pid, sex[0], race[0], eth[0])
        pk = cur.fetchone()[0]
        cur.execute("""INSERT fact.Diagnosis(PatientKey,YearKey,AgeGroupKey,LeukemiaTypeKey,DiagConfirmKey,TreatmentKey,OutcomeKey,MaritalKey,SourceKey,CoCKey,
                                             IncomeKey,RuralUrbanKey,AgeYears,TumorCount,RecordSource)
                       OUTPUT inserted.DiagnosisKey
                       SELECT ?,?,?,?,?,?,NULL,?,
                              (SELECT SourceKey FROM dim.ReportingSource WHERE ReportingSource='Hospital inpatient/outpatient or clinic'),
                              (SELECT CoCKey FROM dim.CoCStatus WHERE CoCFlag='Blank(s)'),?,?,?,?,'WEBAPP'""",
                    pk, year, age_group_key(age), typ[1], conf[0], t[0], mar[0], inc[0], rur[0], age, tumors)
        dk = cur.fetchone()[0]
        cur.execute("INSERT app.Prediction(DiagnosisKey,PredictedClass,EstimatedSurvival,ModelName,ModelVersion) OUTPUT inserted.PredictionKey VALUES (?,?,?,?,?)",
                    dk, label, est, MODEL_NAME, MODEL_VERSION)
        prk = cur.fetchone()[0]
        for h, pr in probs.items():
            cur.execute("INSERT app.PredictionHorizon(PredictionKey,HorizonMonths,ProbabilityDeath) VALUES (?,?,?)", prk, h, round(pr, 5))
        c.commit()
    return jsonify(probability=p, risk=label, estimate=est, horizons={str(h): v for h, v in probs.items()}, patient_id=pid, diagnosis_key=dk,
                   accuracy=METRICS["horizons"]["60"]["test_accuracy"])


@app.get("/api/testcases")
def testcases():
    return jsonify(json.load(open(ROOT / "app" / "testcases.json", encoding="utf-8")))


@app.get("/api/predictions")
def predictions():
    return jsonify(rows("SELECT TOP 10 * FROM rpt.vw_WebAppPredictions ORDER BY PredictionKey DESC"))


@app.get("/")
def index():
    return send_from_directory(app.static_folder, "index.html")


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=int(os.environ.get("PORT", 5000)), debug=False)
