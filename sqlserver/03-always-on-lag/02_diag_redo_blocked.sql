/* DBA Way #03 - Who is blocking redo? Run on the SECONDARY.
   Minimum version: SQL Server 2012 (parallel redo workers: 2016+).
   Redo runs as DB STARTUP / PARALLEL REDO TASK. LCK_M_SCH_M = it waits for a query to release a table. */
SELECT redo.session_id          AS redo_session,
       redo.command,
       redo.wait_type,
       redo.wait_time / 1000    AS wait_s,
       redo.blocking_session_id AS blocker,
       s.login_name,
       s.program_name,
       LEFT(REPLACE(REPLACE(t.text, CHAR(13), ''), CHAR(10), ' '), 60)        AS blocker_query
FROM sys.dm_exec_requests AS redo
JOIN sys.dm_exec_sessions AS s ON s.session_id = redo.blocking_session_id
LEFT JOIN sys.dm_exec_requests AS r ON r.session_id = redo.blocking_session_id
OUTER APPLY sys.dm_exec_sql_text(r.sql_handle) AS t
WHERE redo.command IN (N'DB STARTUP', N'PARALLEL REDO TASK', N'PARALLEL REDO HELP TASK')
  AND redo.blocking_session_id <> 0;
