-- Cause 1: varchar column, nvarchar parameter. Same query, same index, two plans. SQL Server 2012+
-- With SQL_* collations the conversion turns the seek into a scan. With Windows collations it usually stays a (more expensive) seek.
USE Sales;
GO
SET SHOWPLAN_TEXT ON;
GO
DECLARE @p nvarchar(20) = N'TRK0000123456';
SELECT Status, OrderID FROM dbo.Shipments WHERE TrackingCode = @p;
GO
DECLARE @p varchar(20) = 'TRK0000123456';
SELECT Status, OrderID FROM dbo.Shipments WHERE TrackingCode = @p;
GO
SET SHOWPLAN_TEXT OFF;
GO
SET QUOTED_IDENTIFIER ON;
GO
-- Find cached plans with the same problem (parses plan XML: run it off-peak). SQL Server 2012+
WITH XMLNAMESPACES (DEFAULT 'http://schemas.microsoft.com/sqlserver/2004/07/showplan')
SELECT TOP (20) cp.usecounts, c.n.value('@Expression', 'nvarchar(200)') AS conversion, LEFT(t.text, 90) AS query_text
FROM sys.dm_exec_cached_plans AS cp
CROSS APPLY sys.dm_exec_query_plan(cp.plan_handle) AS qp
CROSS APPLY qp.query_plan.nodes('//Warnings/PlanAffectingConvert[@ConvertIssue="Seek Plan"]') AS c(n)
CROSS APPLY sys.dm_exec_sql_text(cp.plan_handle) AS t
ORDER BY cp.usecounts DESC;
