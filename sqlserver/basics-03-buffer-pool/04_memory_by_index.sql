-- Read only. Minimum version: SQL Server 2012. Needs VIEW SERVER STATE (VIEW SERVER PERFORMANCE STATE on 2022+).
-- MB in memory per index, in the database where you run it. On servers with a lot of memory it can take a while. Run it off-peak.
SELECT TOP (10) OBJECT_NAME(p.object_id) AS table_name, i.name AS index_name, COUNT(*)/128 AS memory_MB
FROM sys.dm_os_buffer_descriptors b
JOIN sys.allocation_units a ON a.allocation_unit_id = b.allocation_unit_id
JOIN sys.partitions p ON (a.type IN (1,3) AND p.hobt_id = a.container_id) OR (a.type = 2 AND p.partition_id = a.container_id)
JOIN sys.indexes i ON i.object_id = p.object_id AND i.index_id = p.index_id
WHERE b.database_id = DB_ID() GROUP BY p.object_id, i.name ORDER BY COUNT(*) DESC;
