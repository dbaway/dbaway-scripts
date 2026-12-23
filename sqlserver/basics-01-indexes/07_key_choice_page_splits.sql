-- LAB ONLY. Minimum version: SQL Server 2016. Requires 00_setup.sql (only the database).
-- 50,000 rows inserted one by one, same row size: ever-increasing key vs random GUID key.
USE Sales;
SET NOCOUNT ON;
DROP TABLE IF EXISTS dbo.KeyIncreasing, dbo.KeyGuid;
CREATE TABLE dbo.KeyIncreasing (id bigint NOT NULL PRIMARY KEY CLUSTERED, pad bigint NOT NULL, filler char(120) NOT NULL);  -- pad: same row size as the GUID table
CREATE TABLE dbo.KeyGuid       (id uniqueidentifier NOT NULL PRIMARY KEY CLUSTERED, filler char(120) NOT NULL);

DECLARE @i int = 0;
BEGIN TRAN;
WHILE @i < 50000
BEGIN
    SET @i += 1;
    INSERT dbo.KeyIncreasing VALUES (@i, 0, 'x');
    INSERT dbo.KeyGuid VALUES (NEWID(), 'x');
END;
COMMIT;

SELECT OBJECT_NAME(object_id) AS table_name, page_count AS leaf_pages,
       CAST(avg_page_space_used_in_percent AS decimal(5,1)) AS pct_full, avg_record_size_in_bytes AS row_bytes
FROM sys.dm_db_index_physical_stats(DB_ID(), OBJECT_ID('dbo.KeyIncreasing'), 1, NULL, 'DETAILED') WHERE index_level = 0
UNION ALL
SELECT OBJECT_NAME(object_id), page_count, CAST(avg_page_space_used_in_percent AS decimal(5,1)), avg_record_size_in_bytes
FROM sys.dm_db_index_physical_stats(DB_ID(), OBJECT_ID('dbo.KeyGuid'), 1, NULL, 'DETAILED') WHERE index_level = 0;
