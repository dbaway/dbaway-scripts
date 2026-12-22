-- The usual script: top queries by AVERAGE CPU since they were cached. SQL Server 2008+
-- Kept here to compare with 01: it ranks the slow report first and misses the query that uses the CPU.
SET NOCOUNT ON;
SELECT TOP (5)
       CAST(qs.total_worker_time / 1000.0 / qs.execution_count AS decimal(12,2)) AS avg_cpu_ms,
       qs.execution_count AS execs,
       LEFT(REPLACE(REPLACE(SUBSTRING(t.text, qs.statement_start_offset / 2 + 1, 200), CHAR(13), ' '), CHAR(10), ' '), 90) AS query_text
FROM sys.dm_exec_query_stats AS qs CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) AS t
WHERE t.text LIKE N'%dbo.%'
ORDER BY qs.total_worker_time / qs.execution_count DESC;
