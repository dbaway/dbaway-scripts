-- LAB ONLY. Minimum version: SQL Server 2016. Requires 01_heap_vs_clustered.sql.
-- A calculation on the column prevents the seek. The same calculation on the other side does not.
USE Sales;
SET NOCOUNT ON;
DROP INDEX IF EXISTS IX_Orders_CustomerID ON dbo.Orders; DROP INDEX IF EXISTS IX_Orders_Customer_Date ON dbo.Orders;
CREATE INDEX IX_Orders_CustomerID ON dbo.Orders (CustomerID) INCLUDE (OrderDate, Total);
SET STATISTICS IO ON;

PRINT '== CustomerID + 1 = 4218: index scan';
SELECT OrderID, OrderDate, Total FROM dbo.Orders WHERE CustomerID + 1 = 4218 OPTION (MAXDOP 1);

PRINT '== CustomerID = 4218 - 1: index seek';
SELECT OrderID, OrderDate, Total FROM dbo.Orders WHERE CustomerID = 4218 - 1 OPTION (MAXDOP 1);
SET STATISTICS IO OFF;
