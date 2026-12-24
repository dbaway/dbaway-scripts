-- LAB ONLY: drops and recreates the Sales database. Minimum version: SQL Server 2022 (GENERATE_SERIES)
IF DB_ID('Sales') IS NOT NULL BEGIN ALTER DATABASE Sales SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE Sales; END;
CREATE DATABASE Sales ON (NAME=Sales, FILENAME='/var/opt/mssql/data/Sales.mdf', SIZE=512MB) LOG ON (NAME=Sales_log, FILENAME='/var/opt/mssql/data/Sales_log.ldf', SIZE=1GB);
GO
ALTER DATABASE Sales SET RECOVERY SIMPLE;
GO
USE Sales;
CREATE TABLE dbo.Stock(ProductID int NOT NULL PRIMARY KEY, Qty char(8) NOT NULL);  -- char so the value can be found by reading the .mdf
INSERT dbo.Stock VALUES (7,'STOCK-10');
CREATE TABLE dbo.Orders(OrderID int NOT NULL, CustomerID int NOT NULL, OrderDate datetime2(0) NOT NULL, Status char(1) NOT NULL, Total decimal(10,2) NOT NULL, Notes char(120) NOT NULL);
INSERT dbo.Orders WITH (TABLOCK)
SELECT value,(value*CAST(7919 AS bigint))%50000+1,DATEADD(second,value*63,'2024-01-01'),CASE WHEN value%50=0 THEN 'P' ELSE 'C' END,(value*CAST(37 AS bigint))%90000/100.0+5,'x' FROM GENERATE_SERIES(1,1000000) ORDER BY value;
ALTER TABLE dbo.Orders ADD CONSTRAINT PK_Orders PRIMARY KEY CLUSTERED(OrderID);
CREATE TABLE dbo.Ins(id int NOT NULL PRIMARY KEY, filler char(100) NOT NULL);
CHECKPOINT;
