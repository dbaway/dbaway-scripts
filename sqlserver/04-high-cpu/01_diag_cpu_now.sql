-- Who is burning CPU right now? Measures a 10-second window instead of averages since the last restart.
-- SQL Server 2012+. Needs VIEW SERVER STATE (2022+: VIEW SERVER PERFORMANCE STATE). Read only, no locks on user tables.
-- On servers with a very large plan cache the two snapshots add some CPU of their own: run it once, not in a loop.
SET NOCOUNT ON;
DECLARE @t0 datetime2 = SYSDATETIME(), @cpu0 bigint, @comp0 bigint, @bat0 bigint, @cores int;

SELECT @cpu0 = process_kernel_time_ms + process_user_time_ms, @cores = cpu_count FROM sys.dm_os_sys_info;
SELECT @comp0 = MAX(CASE WHEN counter_name LIKE N'SQL Compilations/sec%' THEN cntr_value ELSE 0 END),
       @bat0  = MAX(CASE WHEN counter_name LIKE N'Batch Requests/sec%'  THEN cntr_value ELSE 0 END)
FROM sys.dm_os_performance_counters WHERE object_name LIKE N'%SQL Statistics%';

SELECT sql_handle, plan_handle, statement_start_offset, statement_end_offset, creation_time,
       execution_count, total_worker_time
INTO #before FROM sys.dm_exec_query_stats;

WAITFOR DELAY '00:00:10';

DECLARE @secs decimal(9,3) = DATEDIFF(MILLISECOND, @t0, SYSDATETIME()) / 1000.0, @cpu_ms bigint;
SELECT @cpu_ms = process_kernel_time_ms + process_user_time_ms - @cpu0 FROM sys.dm_os_sys_info;

SELECT a.query_hash, a.plan_handle, a.sql_handle, a.statement_start_offset AS so, a.statement_end_offset AS eo,
       a.execution_count   - ISNULL(b.execution_count, 0)   AS execs,
       (a.total_worker_time - ISNULL(b.total_worker_time, 0)) / 1000.0 AS cpu_ms
INTO #delta
FROM sys.dm_exec_query_stats AS a
LEFT JOIN #before AS b
  ON b.sql_handle = a.sql_handle AND b.plan_handle = a.plan_handle
 AND b.statement_start_offset = a.statement_start_offset AND b.statement_end_offset = a.statement_end_offset
 AND b.creation_time = a.creation_time
WHERE a.execution_count > ISNULL(b.execution_count, 0);

-- 1) Is it SQL Server, and do finished queries explain it?
SELECT CAST(100.0 * @cpu_ms / (@secs * 1000 * @cores) AS decimal(5,1))      AS sql_cpu_pct_of_server,
       CAST(100.0 * (SELECT SUM(cpu_ms) FROM #delta) / @cpu_ms AS decimal(5,1)) AS explained_by_queries_pct,
       CAST((MAX(CASE WHEN counter_name LIKE N'Batch Requests/sec%'  THEN cntr_value ELSE 0 END) - @bat0)  / @secs AS int) AS batches_per_sec,
       CAST((MAX(CASE WHEN counter_name LIKE N'SQL Compilations/sec%' THEN cntr_value ELSE 0 END) - @comp0) / @secs AS int) AS compiles_per_sec
FROM sys.dm_os_performance_counters WHERE object_name LIKE N'%SQL Statistics%';

-- 2) Which queries? Sorted by TOTAL CPU in the window, not by average.
SELECT TOP (10)
       CAST(100.0 * SUM(d.cpu_ms) / @cpu_ms AS decimal(5,1)) AS pct_of_sql_cpu,
       SUM(d.execs)                                          AS execs,
       CAST(SUM(d.cpu_ms) / SUM(d.execs) AS decimal(12,2))   AS avg_cpu_ms,
       COUNT(DISTINCT d.plan_handle)                         AS plans,
       MAX(d.plan_handle)                                    AS a_plan_handle,
       MAX(LEFT(REPLACE(REPLACE(SUBSTRING(t.text, d.so / 2 + 1,
           (CASE d.eo WHEN -1 THEN DATALENGTH(t.text) ELSE d.eo END - d.so) / 2 + 1), CHAR(13), ' '), CHAR(10), ' '), 90)) AS query_text
FROM #delta AS d CROSS APPLY sys.dm_exec_sql_text(d.sql_handle) AS t
GROUP BY d.query_hash
ORDER BY SUM(d.cpu_ms) DESC;

-- 3) Still running (not in query_stats until they finish)
SELECT TOP (5) r.session_id, r.status, r.cpu_time AS cpu_ms, r.total_elapsed_time AS elapsed_ms, LEFT(t.text, 90) AS query_text
FROM sys.dm_exec_requests AS r CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) AS t
WHERE r.session_id <> @@SPID AND r.cpu_time > 1000 ORDER BY r.cpu_time DESC;
DROP TABLE #before, #delta;
