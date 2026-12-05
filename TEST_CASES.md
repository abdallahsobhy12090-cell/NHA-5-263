# 20 test patients for the Risk predictor

Open tab **5 · Risk predictor**. Either press **Load** next to a patient (fills the form for you) or type the values below, then press **Predict risk**.

Press **Run all 20 (not saved)** to check all of them at once without writing to the database.

Expected results come from model version 2.0 (`ml/models.joblib`). If you retrain the model the numbers can move a little.

## Summary

| # | Patient | Age | Sex | Type | Chemo | Expected result | 5-year death probability |
|---|---|---|---|---|---|---|---|
| 1 | Child with ALL on chemotherapy | 6 | Female | Acute Lymphocytic Leukemia | Yes | to survive beyond 5 years | 7% |
| 2 | Teenager with ALL on chemotherapy | 16 | Male | Acute Lymphocytic Leukemia | Yes | to survive beyond 5 years | 24% |
| 3 | Young adult AML on chemotherapy | 28 | Female | Acute Myeloid Leukemia | Yes | to survive beyond 5 years | 39% |
| 4 | Middle-aged CML on chemotherapy | 45 | Male | Chronic Myeloid Leukemia | Yes | to survive beyond 5 years | 12% |
| 5 | CLL watch-and-wait, age 58 | 58 | Female | Chronic Lymphocytic Leukemia | No | to survive beyond 5 years | 5% |
| 6 | CLL, age 74, widowed | 74 | Male | Chronic Lymphocytic Leukemia | No | to survive beyond 5 years | 43% |
| 7 | Very old CLL patient, no chemo | 88 | Female | Chronic Lymphocytic Leukemia | No | death within 3 years | 70% |
| 8 | Hairy-cell / other lymphocytic, age 52 | 52 | Male | Other Lymphocytic Leukemia | No | to survive beyond 5 years | 8% |
| 9 | AML age 55 on chemotherapy | 55 | Male | Acute Myeloid Leukemia | Yes | death within 2 years | 72% |
| 10 | AML age 68 on chemotherapy | 68 | Female | Acute Myeloid Leukemia | Yes | death within 1 year | 87% |
| 11 | AML age 78, no chemotherapy | 78 | Male | Acute Myeloid Leukemia | No | death within 6 months | 98% |
| 12 | AML age 86, widowed, no chemotherapy | 86 | Female | Acute Myeloid Leukemia | No | death within 6 months | 99% |
| 13 | AML age 92, clinical diagnosis only | 92 | Male | Acute Myeloid Leukemia | No | death within 1 month | 100% |
| 14 | Acute monocytic leukemia age 63, chemo | 63 | Male | Acute Monocytic Leukemia | Yes | death within 1 year | 82% |
| 15 | Acute monocytic leukemia age 82, no chemo | 82 | Female | Acute Monocytic Leukemia | No | death within 1 month | 99% |
| 16 | Other acute leukemia age 70, no chemo | 70 | Male | Other Acute Leukemia | No | death within 1 month | 92% |
| 17 | Other acute leukemia age 89, clinical dx | 89 | Female | Other Acute Leukemia | No | death within 1 month | 99% |
| 18 | Aleukemic/NOS age 91, clinical dx | 91 | Male | Aleukemic, Subleukemic and NOS | No | death within 1 month | 97% |
| 19 | CML age 66 on chemotherapy | 66 | Male | Chronic Myeloid Leukemia | Yes | death within 5 years | 52% |
| 20 | CMML age 80, no chemotherapy | 80 | Male | Other Myeloid/Monocytic Leukemia | No | death within 6 months | 92% |

## Full inputs (every field of the form)

| # | Age | Sex | Race | Race / origin | Leukemia type | Confirmation | Chemo | Radiation | Marital | Income | County type | Tumours |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 6 | Female | White | Hispanic (All Races) | Acute Lymphocytic Leukemia | Positive histology | Yes | None/Unknown | Single (never married) | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 2 | 16 | Male | White | Non-Hispanic White | Acute Lymphocytic Leukemia | Positive histology | Yes | None/Unknown | Single (never married) | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 3 | 28 | Female | Chinese | Non-Hispanic Asian or Pacific Islander | Acute Myeloid Leukemia | Positive histology | Yes | None/Unknown | Married (including common law) | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 4 | 45 | Male | White | Non-Hispanic White | Chronic Myeloid Leukemia | Positive histology | Yes | None/Unknown | Married (including common law) | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 5 | 58 | Female | White | Non-Hispanic White | Chronic Lymphocytic Leukemia | Positive histology | No/Unknown | None/Unknown | Married (including common law) | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 6 | 74 | Male | White | Non-Hispanic White | Chronic Lymphocytic Leukemia | Positive histology | No/Unknown | None/Unknown | Widowed | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 7 | 88 | Female | White | Non-Hispanic White | Chronic Lymphocytic Leukemia | Positive histology | No/Unknown | None/Unknown | Widowed | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 8 | 52 | Male | White | Non-Hispanic White | Other Lymphocytic Leukemia | Positive histology | No/Unknown | None/Unknown | Married (including common law) | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 9 | 55 | Male | Black | Non-Hispanic Black | Acute Myeloid Leukemia | Positive histology | Yes | None/Unknown | Married (including common law) | $50,000 - $54,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 10 | 68 | Female | White | Non-Hispanic White | Acute Myeloid Leukemia | Positive histology | Yes | None/Unknown | Divorced | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 11 | 78 | Male | White | Non-Hispanic White | Acute Myeloid Leukemia | Positive histology | No/Unknown | None/Unknown | Married (including common law) | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 12 | 86 | Female | White | Non-Hispanic White | Acute Myeloid Leukemia | Positive histology | No/Unknown | None/Unknown | Widowed | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 13 | 92 | Male | White | Non-Hispanic White | Acute Myeloid Leukemia | Clinical diagnosis only | No/Unknown | None/Unknown | Widowed | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 14 | 63 | Male | White | Non-Hispanic White | Acute Monocytic Leukemia | Positive histology | Yes | None/Unknown | Married (including common law) | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 15 | 82 | Female | White | Non-Hispanic White | Acute Monocytic Leukemia | Positive histology | No/Unknown | None/Unknown | Widowed | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 16 | 70 | Male | White | Non-Hispanic White | Other Acute Leukemia | Positive histology | No/Unknown | None/Unknown | Married (including common law) | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 17 | 89 | Female | White | Non-Hispanic White | Other Acute Leukemia | Clinical diagnosis only | No/Unknown | None/Unknown | Widowed | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 18 | 91 | Male | White | Non-Hispanic White | Aleukemic, Subleukemic and NOS | Clinical diagnosis only | No/Unknown | None/Unknown | Widowed | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 19 | 66 | Male | White | Non-Hispanic White | Chronic Myeloid Leukemia | Positive histology | Yes | None/Unknown | Widowed | $75,000 - $79,999 | Counties in metropolitan areas ge 1 million pop | 1 |
| 20 | 80 | Male | White | Non-Hispanic White | Other Myeloid/Monocytic Leukemia | Positive histology | No/Unknown | None/Unknown | Married (including common law) | $75,000 - $79,999 | Nonmetropolitan counties adjacent to a metropolitan area | 1 |

## What the 20 cases cover

- survive beyond 5 years (cases 1, 2, 3, 4, 5, 6, 8)
- death within 5 years (19), 3 years (7), 2 years (9), 1 year (10, 14)
- death within 6 months (11, 12, 20) and within 1 month (13, 15, 16, 17, 18)
- young to very old patients, all main leukemia types, with and without chemotherapy
