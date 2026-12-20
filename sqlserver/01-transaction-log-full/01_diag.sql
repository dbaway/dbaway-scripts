/* Diagnosis: why the log can't be truncated. log_reuse_wait_desc: SQL Server 2005+; dm_db_log_space_usage: 2012+ */
SET NOCOUNT ON;
SELECT name, recovery_model_desc, log_reuse_wait_desc
FROM sys.databases WHERE name = N'Sales';
USE Sales;
SELECT CAST(total_log_size_in_bytes / 1048576.0 AS decimal(10,1)) AS total_mb,
       CAST(used_log_space_in_percent AS decimal(5,1))             AS used_pct
FROM sys.dm_db_log_space_usage;
