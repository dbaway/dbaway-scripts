/* Prevention 2 - deadlock trend. The counter is cumulative since startup: sample it and alert on the delta.
   Minimum version: SQL Server 2005 (sys.dm_os_performance_counters). */
SET NOCOUNT ON;
SELECT RTRIM(counter_name) AS counter_name, RTRIM(instance_name) AS instance_name, cntr_value AS since_startup
FROM sys.dm_os_performance_counters
WHERE counter_name = N'Number of Deadlocks/sec' AND instance_name = N'_Total';
