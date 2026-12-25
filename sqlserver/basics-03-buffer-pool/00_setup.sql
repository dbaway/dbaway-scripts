-- LAB ONLY: drops and recreates the Sales database (about 4 GB). Minimum version: SQL Server 2022 (GENERATE_SERIES)
IF DB_ID('Sales') IS NOT NULL BEGIN ALTER DATABASE Sales SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE Sales; END;
CREATE DATABASE Sales ON (NAME=Sales, FILENAME='/var/opt/mssql/data/Sales.mdf', SIZE=5GB) LOG ON (NAME=Sales_log, FILENAME='/var/opt/mssql/data/Sales_log.ldf', SIZE=2GB);
GO
ALTER DATABASE Sales SET RECOVERY SIMPLE;
GO
USE Sales; SET NOCOUNT ON;
-- 8,000,000 orders, 20 per page, about 400,000 pages (3.1 GB)
CREATE TABLE dbo.Orders(OrderID int NOT NULL CONSTRAINT PK_Orders PRIMARY KEY CLUSTERED, CustomerID int NOT NULL, OrderDate datetime2(0) NOT NULL, Status char(1) NOT NULL, Total decimal(10,2) NOT NULL, Notes char(350) NOT NULL);
DECLARE @b int=0;
WHILE @b<8 BEGIN
 INSERT dbo.Orders WITH (TABLOCK) SELECT value,(value*CAST(7919 AS bigint))%50000+1,DATEADD(second,value*8,'2024-01-01'),CASE WHEN value%50=0 THEN 'P' ELSE 'C' END,(value*CAST(37 AS bigint))%90000/100.0+5,'x'
 FROM GENERATE_SERIES(@b*1000000+1,(@b+1)*1000000) ORDER BY value; SET @b+=1; END;
CHECKPOINT;
SELECT index_level,page_count,avg_page_space_used_in_percent FROM sys.dm_db_index_physical_stats(DB_ID(),OBJECT_ID('dbo.Orders'),1,NULL,'DETAILED');
