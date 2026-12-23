-- LAB ONLY. Minimum version: SQL Server 2016. Requires 01_heap_vs_clustered.sql.
-- INCLUDE removes the lookups. The cost: more leaf pages.
USE Sales;
SET NOCOUNT ON;
DROP INDEX IF EXISTS IX_Orders_CustomerID ON dbo.Orders; DROP INDEX IF EXISTS IX_Orders_Customer_Date ON dbo.Orders;
CREATE INDEX IX_Orders_CustomerID ON dbo.Orders (CustomerID);
PRINT '== Leaf pages before INCLUDE';
SELECT page_count FROM sys.dm_db_index_physical_stats(DB_ID(), OBJECT_ID('dbo.Orders'), INDEXPROPERTY(OBJECT_ID('dbo.Orders'), 'IX_Orders_CustomerID', 'IndexID'), NULL, 'DETAILED') WHERE index_level = 0;

CREATE INDEX IX_Orders_CustomerID ON dbo.Orders (CustomerID) INCLUDE (OrderDate, Total) WITH (DROP_EXISTING = ON);
PRINT '== Leaf pages after INCLUDE';
SELECT page_count FROM sys.dm_db_index_physical_stats(DB_ID(), OBJECT_ID('dbo.Orders'), INDEXPROPERTY(OBJECT_ID('dbo.Orders'), 'IX_Orders_CustomerID', 'IndexID'), NULL, 'DETAILED') WHERE index_level = 0;

SET STATISTICS IO ON;
PRINT '== One customer, covering index';
SELECT OrderID, OrderDate, Total FROM dbo.Orders WHERE CustomerID = 4217 OPTION (MAXDOP 1);

PRINT '== 1,000 customers, covering index: seek + range scan, no lookups (compare with 02_key_lookup.sql)';
SELECT SUM(Total) FROM dbo.Orders WHERE CustomerID BETWEEN 1 AND 1000 OPTION (MAXDOP 1, RECOMPILE);
SET STATISTICS IO OFF;
