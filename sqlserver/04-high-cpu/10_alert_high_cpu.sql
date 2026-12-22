-- Prevention: is SQL Server using most of the CPU for a full minute? SQL Server 2012+. Read only.
-- Run it from an Agent job every few minutes. It alerts only if EVERY 10-second sample is above the threshold.
-- It measures the SQL Server process, not the whole machine: if the OS shows 100% and this shows 10%, look at other processes.
SET NOCOUNT ON;
DECLARE @threshold_pct int = 80, @i int = 0, @cpu bigint, @t datetime2, @cores int;
DECLARE @s TABLE (pct decimal(5,1));
SELECT @cpu = process_kernel_time_ms + process_user_time_ms, @cores = cpu_count, @t = SYSDATETIME() FROM sys.dm_os_sys_info;
WHILE @i < 6
BEGIN
    WAITFOR DELAY '00:00:10';
    INSERT @s SELECT 100.0 * (process_kernel_time_ms + process_user_time_ms - @cpu) / (DATEDIFF(MILLISECOND, @t, SYSDATETIME()) * @cores)
    FROM sys.dm_os_sys_info;
    SELECT @cpu = process_kernel_time_ms + process_user_time_ms, @t = SYSDATETIME() FROM sys.dm_os_sys_info;
    SET @i += 1;
END;
SELECT MIN(pct) AS min_pct, CAST(AVG(pct) AS decimal(5,1)) AS avg_pct, MAX(pct) AS max_pct,
       CASE WHEN MIN(pct) >= @threshold_pct THEN 'ALERT' ELSE 'ok' END AS result
FROM @s;
-- In an Agent job: IF (SELECT MIN(pct) FROM @s) >= @threshold_pct RAISERROR(N'SQL Server CPU above %d%% for one minute', 16, 1, @threshold_pct) WITH LOG;
