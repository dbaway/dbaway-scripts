-- Read only. Minimum version: SQL Server 2012. Average write latency of each log file since startup, and the WRITELOG wait
SELECT DB_NAME(v.database_id) AS database_name, v.num_of_writes, CAST(v.io_stall_write_ms*1.0/NULLIF(v.num_of_writes,0) AS decimal(10,2)) AS avg_write_ms, v.num_of_bytes_written/NULLIF(v.num_of_writes,0) AS avg_bytes_per_write
FROM sys.dm_io_virtual_file_stats(NULL,NULL) v JOIN sys.master_files f ON f.database_id=v.database_id AND f.file_id=v.file_id WHERE f.type_desc='LOG' ORDER BY v.io_stall_write_ms DESC;
SELECT wait_type,waiting_tasks_count,wait_time_ms,CAST(wait_time_ms*1.0/NULLIF(waiting_tasks_count,0) AS decimal(10,2)) AS avg_ms FROM sys.dm_os_wait_stats WHERE wait_type='WRITELOG';
