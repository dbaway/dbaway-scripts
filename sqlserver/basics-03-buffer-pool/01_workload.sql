-- LAB ONLY. Minimum version: SQL Server 2016 SP1 (CREATE OR ALTER). The screen: total of 50 consecutive orders, among the last 2,000,000 (25% of the table)
USE Sales;
GO
CREATE OR ALTER PROC dbo.ScreenTotal @from int,@t decimal(12,2) OUTPUT AS SET NOCOUNT ON; SELECT @t=SUM(Total) FROM dbo.Orders WHERE OrderID>=@from AND OrderID<@from+50;
GO
CREATE OR ALTER PROC dbo.Desk @n int AS
BEGIN SET NOCOUNT ON; DECLARE @i int=0,@id int,@t decimal(12,2);
WHILE @i<@n BEGIN SET @id=6000001+ABS(CHECKSUM(NEWID())%1999950); EXEC dbo.ScreenTotal @id,@t OUTPUT; SET @i+=1; END; END
GO
CREATE OR ALTER PROC dbo.Measure @label varchar(40), @n int=50000 AS
BEGIN SET NOCOUNT ON; DECLARE @r bigint,@b bigint,@s bigint,@l bigint,@t datetime2,@ms int;
SELECT @r=num_of_reads,@b=num_of_bytes_read,@s=io_stall_read_ms FROM sys.dm_io_virtual_file_stats(DB_ID(),1);
SELECT @l=logical_reads FROM sys.dm_exec_requests WHERE session_id=@@SPID; SET @t=SYSDATETIME();
EXEC dbo.Desk @n; SET @ms=DATEDIFF(ms,@t,SYSDATETIME());
SELECT @label AS step,(SELECT CAST(value_in_use AS int) FROM sys.configurations WHERE name='max server memory (MB)') AS max_mem_MB,@ms AS ms,(SELECT logical_reads FROM sys.dm_exec_requests WHERE session_id=@@SPID)-@l AS logical_reads,num_of_reads-@r AS disk_reads,(num_of_bytes_read-@b)/1048576 AS disk_MB,CAST((io_stall_read_ms-@s)*1.0/NULLIF(num_of_reads-@r,0) AS decimal(9,2)) AS avg_read_ms,
 (SELECT COUNT(*) FROM sys.dm_os_buffer_descriptors WHERE database_id=DB_ID())/128 AS sales_in_memory_MB,
 (SELECT cntr_value FROM sys.dm_os_performance_counters WHERE counter_name='Page life expectancy' AND object_name LIKE '%Buffer Manager%') AS ple
FROM sys.dm_io_virtual_file_stats(DB_ID(),1); END
GO
DROP INDEX IF EXISTS IX_Orders_Total ON dbo.Orders;
