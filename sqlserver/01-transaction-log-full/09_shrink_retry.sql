/* If the active VLF is at the end of the file the shrink can't proceed: take a log backup and retry. */
SET NOCOUNT ON;
USE Sales;
BACKUP LOG Sales TO DISK = N'/var/opt/mssql/data/Sales_log_04.trn' WITH INIT, COMPRESSION;
DBCC SHRINKFILE (N'Sales_log', 32);
SELECT CAST(size/128.0 AS decimal(10,1)) AS size_mb FROM sys.database_files WHERE name = N'Sales_log';
SELECT COUNT(*) AS vlf_count, SUM(CASE WHEN vlf_active = 1 THEN 1 ELSE 0 END) AS active_vlfs
FROM sys.dm_db_log_info(DB_ID(N'Sales'));
