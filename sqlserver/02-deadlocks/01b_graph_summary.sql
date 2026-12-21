/* One row per process in the latest deadlock: the "sentence" of the deadlock.
   Minimum version: SQL Server 2012. */
SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON;   -- required by XML methods (sqlcmd defaults to OFF)
WITH g AS (
    SELECT TOP (1) x.query('(data/value/deadlock)[1]') AS dl
    FROM (SELECT CAST(event_data AS xml) AS ev
          FROM sys.fn_xe_file_target_read_file(N'system_health*.xel', NULL, NULL, NULL)
          WHERE object_name = N'xml_deadlock_report') AS t
    CROSS APPLY ev.nodes('/event') AS n(x)
    ORDER BY x.value('(@timestamp)[1]', 'datetime2') DESC)
SELECT p.value('@spid', 'int')                         AS spid,
       CASE WHEN p.value('@id', 'varchar(50)') = g.dl.value('(deadlock/victim-list/victimProcess/@id)[1]', 'varchar(50)')
            THEN 'VICTIM' ELSE 'survivor' END          AS role,
       p.value('@isolationlevel', 'varchar(40)')       AS isolation_level,
       p.value('@lockMode', 'varchar(10)')             AS wait_mode,
       p.value('@waitresource', 'varchar(80)')         AS wait_resource,
       LTRIM(REPLACE(REPLACE(p.value('(inputbuf)[1]', 'nvarchar(200)'), CHAR(10), ' '), CHAR(13), ' ')) AS input_buffer
FROM g CROSS APPLY g.dl.nodes('deadlock/process-list/process') AS pl(p);

WITH g AS (
    SELECT TOP (1) x.query('(data/value/deadlock)[1]') AS dl
    FROM (SELECT CAST(event_data AS xml) AS ev
          FROM sys.fn_xe_file_target_read_file(N'system_health*.xel', NULL, NULL, NULL)
          WHERE object_name = N'xml_deadlock_report') AS t
    CROSS APPLY ev.nodes('/event') AS n(x)
    ORDER BY x.value('(@timestamp)[1]', 'datetime2') DESC)
SELECT r.value('local-name(.)', 'varchar(20)')         AS resource_type,
       r.value('@objectname', 'varchar(60)')           AS object_name,
       r.value('@indexname', 'varchar(60)')            AS index_name,
       o.value('@id', 'varchar(30)')                   AS owner_process,
       o.value('@mode', 'varchar(5)')                  AS owner_mode,
       w.value('@id', 'varchar(30)')                   AS waiter_process,
       w.value('@mode', 'varchar(5)')                  AS waiter_mode,
       w.value('@requestType', 'varchar(10)')          AS request_type
FROM g CROSS APPLY g.dl.nodes('deadlock/resource-list/*') AS rl(r)
OUTER APPLY r.nodes('owner-list/owner[not(@requestType)]') AS ol(o)   -- granted locks only
OUTER APPLY r.nodes('waiter-list/waiter') AS wl(w);
