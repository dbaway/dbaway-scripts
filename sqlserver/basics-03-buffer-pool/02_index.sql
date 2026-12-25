-- LAB ONLY. Minimum version: SQL Server 2016. The same screen, the same memory, a narrower index
USE Sales; SET NOCOUNT ON;
CREATE UNIQUE INDEX IX_Orders_Total ON dbo.Orders(OrderID) INCLUDE(Total);  -- offline build: blocks writes while it runs. ONLINE=ON needs Enterprise
SELECT i.name,SUM(a.used_pages) AS pages,SUM(a.used_pages)/128 AS MB FROM sys.indexes i JOIN sys.partitions p ON p.object_id=i.object_id AND p.index_id=i.index_id JOIN sys.allocation_units a ON a.container_id=p.hobt_id WHERE i.object_id=OBJECT_ID('dbo.Orders') GROUP BY i.name;
