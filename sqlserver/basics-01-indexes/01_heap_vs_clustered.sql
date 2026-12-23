-- LAB ONLY. Minimum version: SQL Server 2016. Run right after 00_setup.sql.
-- The same query on a heap and on a clustered index.
USE Sales;
SET NOCOUNT ON;
SET STATISTICS IO ON;

PRINT '== Heap: table scan';
SELECT OrderID, OrderDate, Total FROM dbo.Orders WHERE OrderID = 734512 OPTION (MAXDOP 1);

SET STATISTICS IO OFF;
-- Impact: building a clustered index rewrites the table and blocks it (ONLINE = ON requires Enterprise edition).
ALTER TABLE dbo.Orders ADD CONSTRAINT PK_Orders PRIMARY KEY CLUSTERED (OrderID);
SET STATISTICS IO ON;

PRINT '== Clustered index: root, intermediate page, leaf';
SELECT OrderID, OrderDate, Total FROM dbo.Orders WHERE OrderID = 734512;

SET STATISTICS IO OFF;
PRINT '== Levels of the tree (index_level 0 = leaf = the table itself)';
SELECT index_level, page_count, record_count
FROM sys.dm_db_index_physical_stats(DB_ID(), OBJECT_ID('dbo.Orders'), 1, NULL, 'DETAILED')
ORDER BY index_level DESC;
