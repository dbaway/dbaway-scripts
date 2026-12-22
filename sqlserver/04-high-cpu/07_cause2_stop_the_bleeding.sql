-- Cause 2, emergency: remove ONE plan, not the whole cache. SQL Server 2008+ (plan_handle argument)
-- The next caller compiles a new plan. If that caller is the big customer, the problem comes back: apply 08 too.
USE Sales;
DECLARE @h varbinary(64), @sql nvarchar(300);
SELECT @h = plan_handle FROM sys.dm_exec_procedure_stats
WHERE object_id = OBJECT_ID(N'dbo.GetCustomerTotals') AND database_id = DB_ID();
SET @sql = N'DBCC FREEPROCCACHE (' + CONVERT(nvarchar(200), @h, 1) + N') WITH NO_INFOMSGS;';
EXEC (@sql);
