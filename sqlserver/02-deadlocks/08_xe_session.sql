/* Prevention 1 - dedicated Extended Events session that keeps deadlock graphs in its own files.
   Minimum version: SQL Server 2012 (xml_deadlock_report on event_file). Adjust the path for Windows. */
IF EXISTS (SELECT 1 FROM sys.server_event_sessions WHERE name = N'dbaway_deadlocks')
    DROP EVENT SESSION dbaway_deadlocks ON SERVER;
CREATE EVENT SESSION dbaway_deadlocks ON SERVER
ADD EVENT sqlserver.xml_deadlock_report
ADD TARGET package0.event_file (SET filename = N'/var/opt/mssql/log/dbaway_deadlocks.xel',
                                    max_file_size = 50, max_rollover_files = 10)   -- MB / files
WITH (STARTUP_STATE = ON);
ALTER EVENT SESSION dbaway_deadlocks ON SERVER STATE = START;
