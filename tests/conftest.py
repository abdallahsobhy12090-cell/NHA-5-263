"""Shared fixtures. Set the DB_SERVER environment variable to test another server (Express: localhost + backslash + SQLEXPRESS)."""
import os
import pyodbc
import pytest


@pytest.fixture(scope="session")
def db():
    server = os.environ.get("DB_SERVER", "localhost")
    connection = pyodbc.connect(
        "DRIVER={ODBC Driver 18 for SQL Server};"
        f"SERVER={server};DATABASE=LeukemiaDW;Trusted_Connection=yes;TrustServerCertificate=yes"
    )
    yield connection
    connection.close()


@pytest.fixture(scope="session")
def scalar(db):
    """scalar('SELECT ...') -> first value of the first row"""
    def run(sql):
        return db.cursor().execute(sql).fetchone()[0]
    return run
