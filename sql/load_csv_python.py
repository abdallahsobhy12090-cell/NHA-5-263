"""
Alternative to the BULK INSERT step (use it if SQL Server cannot read the CSV file).

It runs steps 1-4 for you:
    01_create_database_and_schema.sql   (drops and recreates LeukemiaDW)
    load the CSV into stg.cancer_raw    (this script, with pandas)
    03_transform_staging_to_star.sql
    04_reporting_views.sql

Usage (PowerShell, from the project folder):
    python sql/load_csv_python.py "C:\\path\\to\\cancer_data.csv"
    python sql/load_csv_python.py "C:\\path\\to\\cancer_data.csv" "localhost\\SQLEXPRESS"
"""
import re
import sys
from pathlib import Path

import pandas as pd
import pyodbc

CSV_PATH = sys.argv[1]
SERVER = sys.argv[2] if len(sys.argv) > 2 else "localhost"
SQL_DIR = Path(__file__).resolve().parent
COLUMN_COUNT = 33


def connect(database):
    return pyodbc.connect(
        "DRIVER={ODBC Driver 18 for SQL Server};"
        f"SERVER={SERVER};DATABASE={database};"
        "Trusted_Connection=yes;TrustServerCertificate=yes",
        autocommit=True,
    )


def run_script(file_name, database):
    """Run a .sql file batch by batch (batches are separated by GO lines)."""
    print("running", file_name)
    text = (SQL_DIR / file_name).read_text(encoding="utf-8")
    connection = connect(database)

    for batch in re.split(r"^\s*GO\s*$", text, flags=re.M | re.I):
        if batch.strip():
            connection.cursor().execute(batch)

    connection.close()


def load_staging():
    """Read the CSV with pandas and insert every row into stg.cancer_raw."""
    print("reading", CSV_PATH)
    table = pd.read_csv(CSV_PATH, dtype=str, keep_default_na=False)

    connection = connect("LeukemiaDW")
    cursor = connection.cursor()
    cursor.fast_executemany = True

    placeholders = ",".join("?" * COLUMN_COUNT)
    cursor.executemany(f"INSERT INTO stg.cancer_raw VALUES ({placeholders})", table.values.tolist())

    connection.close()
    print("staged rows:", len(table))


run_script("01_create_database_and_schema.sql", "master")
load_staging()
run_script("03_transform_staging_to_star.sql", "LeukemiaDW")
run_script("04_reporting_views.sql", "LeukemiaDW")
print("done")
