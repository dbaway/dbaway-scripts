-- Cause 3: how many cached plans were used only once? SQL Server 2008+. Read only.
SET NOCOUNT ON;
SELECT objtype, COUNT(*) AS plans, SUM(CASE WHEN usecounts = 1 THEN 1 ELSE 0 END) AS used_once,
       SUM(CAST(size_in_bytes AS bigint)) / 1048576 AS mb
FROM sys.dm_exec_cached_plans GROUP BY objtype ORDER BY plans DESC;
-- Same query, different text: one query_hash with many plans
SELECT TOP (5) qs.query_hash, COUNT(*) AS cached_copies, MIN(LEFT(t.text, 60)) AS sample_text
FROM sys.dm_exec_query_stats AS qs CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) AS t
GROUP BY qs.query_hash HAVING COUNT(*) > 50 ORDER BY COUNT(*) DESC;
