/* Read deadlock graphs captured by the built-in system_health session.
   Minimum version: SQL Server 2012 (system_health event_file target).
   SQL Server 2008/2008 R2: read the ring_buffer target of system_health instead.
   Save a deadlock_graph value as .xdl to open it as a picture in SSMS. */
SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON;   -- required by XML methods (sqlcmd defaults to OFF)
SELECT x.value('(@timestamp)[1]', 'datetime2')                         AS utc_time,
       x.value('(data/value/deadlock/victim-list/victimProcess/@id)[1]', 'varchar(50)') AS victim,
       x.query('(data/value/deadlock)[1]')                              AS deadlock_graph
FROM (SELECT CAST(event_data AS xml) AS ev
      FROM sys.fn_xe_file_target_read_file(N'system_health*.xel', NULL, NULL, NULL)
      WHERE object_name = N'xml_deadlock_report') AS t
CROSS APPLY ev.nodes('/event') AS n(x)
ORDER BY utc_time DESC;
