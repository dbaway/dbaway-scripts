/* DBA Way #02 - Lab: deadlocks
   Minimum version: SQL Server 2012. Tested on SQL Server 2022 CU28 Developer (Linux).
   LAB ONLY: drops and recreates the Sales database. */
SET NOCOUNT ON;
IF DB_ID(N'Sales') IS NOT NULL
BEGIN
    ALTER DATABASE Sales SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Sales;
END;
CREATE DATABASE Sales;
ALTER DATABASE Sales SET RECOVERY SIMPLE;
GO
USE Sales;
CREATE TABLE dbo.Customers (
    CustomerID int          NOT NULL CONSTRAINT PK_Customers PRIMARY KEY,
    Name       nvarchar(60) NOT NULL,
    Balance    decimal(12,2) NOT NULL DEFAULT 0);
CREATE TABLE dbo.Orders (
    OrderID    int          NOT NULL CONSTRAINT PK_Orders PRIMARY KEY,   -- clustered
    CustomerID int          NOT NULL,
    Status     varchar(10)  NOT NULL DEFAULT 'NEW',
    Amount     decimal(12,2) NOT NULL,
    Notes      char(200)    NOT NULL DEFAULT '');
CREATE TABLE dbo.Products (
    ProductID  int          NOT NULL CONSTRAINT PK_Products PRIMARY KEY,
    Name       nvarchar(60) NOT NULL,
    Stock      int          NOT NULL);
GO
-- 50,000 customers, 200,000 orders (~4 per customer), 100 products
WITH n AS (SELECT TOP (200000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS i
           FROM sys.all_objects a CROSS JOIN sys.all_objects b)
INSERT dbo.Orders (OrderID, CustomerID, Amount)
SELECT i, 1 + (i * 7919) % 50000, (i % 500) + 0.99 FROM n;
INSERT dbo.Customers (CustomerID, Name)
SELECT DISTINCT CustomerID, CONCAT(N'Customer ', CustomerID) FROM dbo.Orders;
INSERT dbo.Products (ProductID, Name, Stock)
SELECT TOP (100) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)), N'Product', 1000 FROM sys.all_objects;
-- Narrow nonclustered index WITHOUT included columns (sets up cause 2)
CREATE NONCLUSTERED INDEX IX_Orders_CustomerID ON dbo.Orders (CustomerID);
GO
