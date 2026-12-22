-- LAB ONLY. Cause 2: the plan leaves the cache and the next caller is the biggest customer.
-- In production the same thing happens after a restart, a statistics update, memory pressure or an index change.
-- Which caller comes first is luck. The loop repeats until customer 1 (400,000 rows) wins, so the lab is repeatable.
SET QUOTED_IDENTIFIER ON;
DECLARE @compiled_for varchar(40) = '', @tries int = 0;
WHILE @compiled_for <> '(1)' AND @tries < 50
BEGIN
    EXEC sp_recompile N'dbo.GetCustomerTotals';
    EXEC dbo.GetCustomerTotals @CustomerID = 1;
    WITH XMLNAMESPACES (DEFAULT 'http://schemas.microsoft.com/sqlserver/2004/07/showplan')
    SELECT @compiled_for = qp.query_plan.value('(//ParameterList/ColumnReference/@ParameterCompiledValue)[1]', 'varchar(40)')
    FROM sys.dm_exec_procedure_stats AS ps CROSS APPLY sys.dm_exec_query_plan(ps.plan_handle) AS qp
    WHERE ps.object_id = OBJECT_ID(N'dbo.GetCustomerTotals') AND ps.database_id = DB_ID();
    SET @tries += 1;
END;
