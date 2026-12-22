-- Cause 2: which parameter value was the cached plan compiled for? SQL Server 2012+. Read only.
USE Sales;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
WITH XMLNAMESPACES (DEFAULT 'http://schemas.microsoft.com/sqlserver/2004/07/showplan')
SELECT ps.plan_handle, ps.cached_time, ps.execution_count AS execs,
       CAST(ps.total_worker_time / 1000.0 / ps.execution_count AS decimal(10,2)) AS avg_cpu_ms,
       CAST(ps.min_worker_time / 1000.0 AS decimal(10,2)) AS min_cpu_ms,
       qp.query_plan.value('(//ParameterList/ColumnReference/@ParameterCompiledValue)[1]', 'varchar(40)') AS compiled_for,
       qp.query_plan.value('(//RelOp[@PhysicalOp="Clustered Index Scan" or @PhysicalOp="Index Seek"]/@PhysicalOp)[1]', 'varchar(40)') AS access_method
FROM sys.dm_exec_procedure_stats AS ps CROSS APPLY sys.dm_exec_query_plan(ps.plan_handle) AS qp
WHERE ps.object_id = OBJECT_ID(N'dbo.GetCustomerTotals') AND ps.database_id = DB_ID();
