-- LAB ONLY. Minimum version: SQL Server 2016. Requires 01_heap_vs_clustered.sql.
-- Same composite index, two filters: leading column + second column, and second column only.
USE Sales;
SET NOCOUNT ON;
DROP INDEX IF EXISTS IX_Orders_CustomerID ON dbo.Orders; DROP INDEX IF EXISTS IX_Orders_Customer_Date ON dbo.Orders;
CREATE INDEX IX_Orders_Customer_Date ON dbo.Orders (CustomerID, OrderDate) INCLUDE (Total);
SET STATISTICS IO ON;

PRINT '== One customer, one year: seek';
SELECT OrderID, OrderDate, Total FROM dbo.Orders WHERE CustomerID = 4217 AND OrderDate >= '2025-01-01' AND OrderDate < '2026-01-01' OPTION (MAXDOP 1);

PRINT '== One day, all customers: index scan';
SELECT COUNT(*) AS orders, SUM(Total) AS total FROM dbo.Orders WHERE OrderDate >= '2025-06-02' AND OrderDate < '2025-06-03' OPTION (MAXDOP 1);
SET STATISTICS IO OFF;
