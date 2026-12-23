-- Read only by itself, but it runs your query for real. Minimum version: SQL Server 2005.
-- 1. In Management Studio, turn on Include Actual Execution Plan (Ctrl+M).
-- 2. Replace the sample query with yours. Look for "logical reads" in the Messages tab.
-- 3. In the plan: compare rows read with rows returned in each seek, and check Number of Executions in each Key Lookup.
SET STATISTICS IO ON;

SELECT OrderID, OrderDate, Total FROM Sales.dbo.Orders WHERE CustomerID = 4217;

SET STATISTICS IO OFF;
