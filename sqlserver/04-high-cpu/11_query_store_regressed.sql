-- Prevention: which queries cost more CPU per execution than before? Query Store, SQL Server 2016+.
-- On by default for NEW databases since SQL Server 2022. Databases restored or upgraded keep their old setting.
-- To enable: ALTER DATABASE Sales SET QUERY_STORE = ON (OPERATION_MODE = READ_WRITE, QUERY_CAPTURE_MODE = AUTO);
USE Sales;
SET NOCOUNT ON;
DECLARE @recent_minutes int = 60;   -- not shorter than the Query Store interval (60 minutes by default)
DECLARE @recent datetimeoffset = DATEADD(MINUTE, -@recent_minutes, SYSUTCDATETIME()), @base datetimeoffset = DATEADD(DAY, -7, SYSUTCDATETIME());
WITH s AS (
    SELECT p.query_id, CASE WHEN i.start_time >= @recent THEN 1 ELSE 0 END AS is_recent, rs.plan_id,
           rs.count_executions AS n, rs.avg_cpu_time * rs.count_executions AS cpu_us
    FROM sys.query_store_runtime_stats AS rs
    JOIN sys.query_store_runtime_stats_interval AS i ON i.runtime_stats_interval_id = rs.runtime_stats_interval_id
    JOIN sys.query_store_plan AS p ON p.plan_id = rs.plan_id
    WHERE i.start_time >= @base
), a AS (
    SELECT query_id, COUNT(DISTINCT plan_id) AS plans,
           SUM(CASE WHEN is_recent = 1 THEN cpu_us END) / NULLIF(SUM(CASE WHEN is_recent = 1 THEN n END), 0) / 1000 AS recent_ms,
           SUM(CASE WHEN is_recent = 0 THEN cpu_us END) / NULLIF(SUM(CASE WHEN is_recent = 0 THEN n END), 0) / 1000 AS before_ms,
           SUM(CASE WHEN is_recent = 1 THEN cpu_us END) / 1000 AS recent_total_ms
    FROM s GROUP BY query_id
)
SELECT TOP (10) a.query_id, a.plans, CAST(a.before_ms AS decimal(12,2)) AS before_ms, CAST(a.recent_ms AS decimal(12,2)) AS recent_ms,
       CAST(a.recent_total_ms AS bigint) AS recent_total_ms, LEFT(t.query_sql_text, 90) AS query_text
FROM a JOIN sys.query_store_query AS q ON q.query_id = a.query_id
JOIN sys.query_store_query_text AS t ON t.query_text_id = q.query_text_id
WHERE a.recent_ms > a.before_ms * 2
ORDER BY a.recent_total_ms DESC;
