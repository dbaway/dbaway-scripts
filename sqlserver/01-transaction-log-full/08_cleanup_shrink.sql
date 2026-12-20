/* Fix the cause (log backups), empty and remove the emergency log file, then shrink to an explicit target.
   sys.dm_db_log_info: SQL Server 2016 SP2+. */
SET NOCOUNT ON;
USE Sales;
BACKUP LOG Sales TO DISK = N'/var/opt/mssql/data/Sales_log_02.trn' WITH INIT, COMPRESSION;
BACKUP LOG Sales TO DISK = N'/var/opt/mssql/data/Sales_log_03.trn' WITH INIT, COMPRESSION;
DBCC SHRINKFILE (N'Sales_log2', EMPTYFILE);
ALTER DATABASE Sales REMOVE FILE Sales_log2;
SELECT COUNT(*) AS vlf_count, SUM(CASE WHEN vlf_active = 1 THEN 1 ELSE 0 END) AS active_vlfs
FROM sys.dm_db_log_info(DB_ID(N'Sales'));
DBCC SHRINKFILE (N'Sales_log', 32);  -- explicit target in MB, never to zero
SELECT COUNT(*) AS vlf_count, SUM(CASE WHEN vlf_active = 1 THEN 1 ELSE 0 END) AS active_vlfs
FROM sys.dm_db_log_info(DB_ID(N'Sales'));
