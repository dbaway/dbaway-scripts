-- LAB ONLY. Minimum version: SQL Server 2016. The same 10,000 inserts: one COMMIT per row, one COMMIT in total, delayed durability (3 runs)
ALTER DATABASE Sales SET DELAYED_DURABILITY=ALLOWED;  -- with DISABLED (default) the COMMIT option is ignored
GO
USE Sales; SET NOCOUNT ON;
DECLARE @r int=1,@m int,@i int,@t datetime2,@w bigint,@b bigint,@ms int,@wt bigint;
WHILE @r<=3 BEGIN SET @m=1; WHILE @m<=3 BEGIN
 TRUNCATE TABLE dbo.Ins; CHECKPOINT; SET @i=0;
 SELECT @w=num_of_writes,@b=num_of_bytes_written FROM sys.dm_io_virtual_file_stats(DB_ID(),2);
 SELECT @wt=wait_time_ms FROM sys.dm_exec_session_wait_stats WHERE session_id=@@SPID AND wait_type='WRITELOG';
 SET @t=SYSDATETIME();
 IF @m=2 BEGIN TRAN;
 WHILE @i<10000 BEGIN SET @i+=1;
  IF @m=3 BEGIN BEGIN TRAN; INSERT dbo.Ins VALUES(@i,'x'); COMMIT TRAN WITH (DELAYED_DURABILITY=ON); END ELSE INSERT dbo.Ins VALUES(@i,'x'); END
 IF @m=2 COMMIT;
 SET @ms=DATEDIFF(ms,@t,SYSDATETIME());
 SELECT @r AS run,CHOOSE(@m,'commit per row','one commit','per row, delayed durability') AS mode,@ms AS ms,num_of_writes-@w AS log_writes,(num_of_bytes_written-@b)/1024 AS log_KB,
  ISNULL((SELECT wait_time_ms FROM sys.dm_exec_session_wait_stats WHERE session_id=@@SPID AND wait_type='WRITELOG'),0)-ISNULL(@wt,0) AS writelog_ms FROM sys.dm_io_virtual_file_stats(DB_ID(),2);
 SET @m+=1; END; SET @r+=1; END
