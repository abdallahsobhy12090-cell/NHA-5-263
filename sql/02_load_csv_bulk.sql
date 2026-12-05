/* =====================================================================
   STEP 2  -  LOAD THE CSV INTO stg.cancer_raw  (BULK INSERT)
   ---------------------------------------------------------------------
   Before running:
     1. Copy cancer_data.csv to a folder the SQL Server service can read,
        for example  C:\LeukemiaData\cancer_data.csv
     2. If you used another folder, edit @CsvPath below.

   If you get "Operating system error code 5 (Access is denied)":
     give the SQL Server service account Read permission on that folder
       Developer / default instance :  NT SERVICE\MSSQLSERVER
       Express                      :  NT SERVICE\MSSQL$SQLEXPRESS
   or use  sql/load_csv_python.py  instead.
   ===================================================================== */

USE LeukemiaDW;
GO

SET NOCOUNT ON;

DECLARE @CsvPath  NVARCHAR(400) = N'C:\LeukemiaData\cancer_data.csv';
DECLARE @Sql      NVARCHAR(MAX);

SET @Sql = N'
    TRUNCATE TABLE stg.cancer_raw;

    BULK INSERT stg.cancer_raw
    FROM ''' + @CsvPath + N'''
    WITH
    (
        FORMAT     = ''CSV'',
        FIELDQUOTE = ''"'',
        FIRSTROW   = 2,
        CODEPAGE   = ''65001'',
        TABLOCK
    );';

EXEC sys.sp_executesql @Sql;

SELECT COUNT(*) AS staged_rows          -- expected: 290985
FROM stg.cancer_raw;
GO
