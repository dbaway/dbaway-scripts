/* Emergency: add a second log file on another volume (all versions).
   sys.dm_db_log_info: SQL Server 2016 SP2+. */
SET NOCOUNT ON;
ALTER DATABASE Sales ADD LOG FILE (NAME = N'Sales_log2', FILENAME = N'/var/opt/mssql/data/Sales_log2.ldf', SIZE = 64MB, FILEGROWTH = 64MB);
USE Sales;
SELECT name, CAST(size/128.0 AS decimal(10,1)) AS size_mb FROM sys.database_files WHERE type_desc = 'LOG';
-- (in the lab the cause is fixed with KILL + log backup; then the extra file is removed in 08)
