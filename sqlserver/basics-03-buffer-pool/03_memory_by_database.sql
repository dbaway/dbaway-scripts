-- Read only. Minimum version: SQL Server 2012. Needs VIEW SERVER STATE (VIEW SERVER PERFORMANCE STATE on 2022+).
-- It reads one row per page in memory: on servers with a lot of memory it can take a while. Run it off-peak.
SELECT CASE database_id WHEN 32767 THEN 'ResourceDb' ELSE DB_NAME(database_id) END AS database_name, COUNT(*)/128 AS memory_MB, SUM(CAST(is_modified AS int))/128 AS dirty_MB
FROM sys.dm_os_buffer_descriptors GROUP BY database_id ORDER BY memory_MB DESC;
