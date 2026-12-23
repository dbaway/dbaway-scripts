-- LAB ONLY. Minimum version: SQL Server 2016. Requires 01_heap_vs_clustered.sql.
-- A nonclustered index with key lookups: great for one customer, a bad deal for 1,000.
USE Sales;
SET NOCOUNT ON;
DROP INDEX IF EXISTS IX_Orders_CustomerID ON dbo.Orders; DROP INDEX IF EXISTS IX_Orders_Customer_Date ON dbo.Orders;
SET STATISTICS IO ON;

PRINT '== One customer, no index on CustomerID: clustered index scan';
SELECT OrderID, OrderDate, Total FROM dbo.Orders WHERE CustomerID = 4217 OPTION (MAXDOP 1);

SET STATISTICS IO OFF;
CREATE INDEX IX_Orders_CustomerID ON dbo.Orders (CustomerID);
SET STATISTICS IO ON;

PRINT '== One customer: index seek + 20 key lookups';
SELECT OrderID, OrderDate, Total FROM dbo.Orders WHERE CustomerID = 4217 OPTION (MAXDOP 1);

PRINT '== 1,000 customers: SQL Server chooses the scan';
SELECT SUM(Total) FROM dbo.Orders WHERE CustomerID BETWEEN 1 AND 1000 OPTION (MAXDOP 1, RECOMPILE);

PRINT '== 1,000 customers, index forced: 20,000 key lookups';
SELECT SUM(Total) FROM dbo.Orders WITH (INDEX (IX_Orders_CustomerID), FORCESEEK) WHERE CustomerID BETWEEN 1 AND 1000 OPTION (MAXDOP 1, RECOMPILE);
SET STATISTICS IO OFF;
