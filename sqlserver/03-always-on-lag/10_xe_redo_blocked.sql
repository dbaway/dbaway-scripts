/* DBA Way #03 - Prevention: find past redo blocking. Run on the SECONDARY.
   Minimum version: SQL Server 2012. The built-in AlwaysOn_health session records lock_redo_blocked;
   the session must be running (it starts by itself when the AG wizard creates the group). */
SET QUOTED_IDENTIFIER ON;   -- required by .value(); sqlcmd turns it off by default
GO
SELECT CAST(event_data AS xml).value('(/event/@timestamp)[1]', 'datetime2(0)') AS utc_time,
       object_name
FROM sys.fn_xe_file_target_read_file(N'AlwaysOn_health*.xel', NULL, NULL, NULL)
WHERE object_name = N'lock_redo_blocked'
ORDER BY utc_time DESC;
GO
-- If it is not running:
-- ALTER EVENT SESSION AlwaysOn_health ON SERVER WITH (STARTUP_STATE = ON);
-- ALTER EVENT SESSION AlwaysOn_health ON SERVER STATE = START;
