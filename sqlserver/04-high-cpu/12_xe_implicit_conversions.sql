-- Prevention: catch conversions that cancel an index seek, when the plan is compiled. SQL Server 2012+
-- Fires once per compilation, so it is cheap on a server that reuses plans. Try it in test before each release.
CREATE EVENT SESSION [dbaway_implicit_conversions] ON SERVER
ADD EVENT sqlserver.plan_affecting_convert (
    ACTION (sqlserver.client_app_name, sqlserver.database_name, sqlserver.sql_text)
    WHERE convert_issue = 2)                      -- 2 = Seek Plan
ADD TARGET package0.event_file (SET filename = N'dbaway_implicit_conversions.xel', max_file_size = 20, max_rollover_files = 4)
WITH (MAX_DISPATCH_LATENCY = 5 SECONDS);
ALTER EVENT SESSION [dbaway_implicit_conversions] ON SERVER STATE = START;
-- Stop and remove: DROP EVENT SESSION [dbaway_implicit_conversions] ON SERVER;
