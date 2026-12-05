"""Run a .sql file (split on GO) against LeukemiaDW:  python run_sql.py file.sql [database]"""
import sys, re, pyodbc
path = sys.argv[1]; db = sys.argv[2] if len(sys.argv) > 2 else "LeukemiaDW"
conn = pyodbc.connect(f"DRIVER={{ODBC Driver 18 for SQL Server}};SERVER=localhost;DATABASE={db};Trusted_Connection=yes;TrustServerCertificate=yes", autocommit=True)
for batch in re.split(r"^\s*GO\s*$", open(path, encoding="utf-8").read(), flags=re.M | re.I):
    if batch.strip():
        cur = conn.cursor(); cur.execute(batch)
        try:
            cols = [c[0] for c in cur.description]; print(cols)
            for r in cur.fetchall(): print(list(r))
        except Exception: pass
