-- LAB ONLY. Drops and recreates the Sales database. SQL Server 2022+ (GENERATE_SERIES; tested on 2022 CU28)
-- Skewed on purpose: customer 1 owns 40% of dbo.Orders.
SET NOCOUNT ON;
USE master;
IF DB_ID(N'Sales') IS NOT NULL
BEGIN
    ALTER DATABASE Sales SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Sales;
END;
CREATE DATABASE Sales COLLATE SQL_Latin1_General_CP1_CI_AS;
ALTER DATABASE Sales SET RECOVERY SIMPLE;
GO
USE Sales;
SET NOCOUNT ON;
CREATE TABLE dbo.Regions   (RegionID int NOT NULL PRIMARY KEY, Name varchar(40) NOT NULL);
CREATE TABLE dbo.Customers (CustomerID int NOT NULL PRIMARY KEY, Name varchar(60) NOT NULL, RegionID int NOT NULL REFERENCES dbo.Regions);
CREATE TABLE dbo.Carriers  (CarrierID int NOT NULL PRIMARY KEY, Name varchar(40) NOT NULL);
CREATE TABLE dbo.Orders
(
    OrderID    int           NOT NULL CONSTRAINT PK_Orders PRIMARY KEY,
    CustomerID int           NOT NULL,
    OrderDate  datetime2(0)  NOT NULL,
    Amount     decimal(10,2) NOT NULL,
    Notes      char(60)      NOT NULL DEFAULT ''
);
CREATE TABLE dbo.Shipments
(
    ShipmentID   int         NOT NULL CONSTRAINT PK_Shipments PRIMARY KEY,
    OrderID      int         NOT NULL,
    CarrierID    int         NOT NULL,
    TrackingCode varchar(20) NOT NULL,      -- varchar: the application will search it with nvarchar
    Status       varchar(12) NOT NULL
);
INSERT dbo.Regions   SELECT value, CONCAT('Region ', value) FROM GENERATE_SERIES(1, 20);
INSERT dbo.Carriers  SELECT value, CONCAT('Carrier ', value) FROM GENERATE_SERIES(1, 10);
INSERT dbo.Customers SELECT value, CONCAT('Customer ', value), 1 + value % 20 FROM GENERATE_SERIES(1, 200000);
INSERT dbo.Orders WITH (TABLOCK) (OrderID, CustomerID, OrderDate, Amount)
SELECT value,
       CASE WHEN value % 10 < 4 THEN 1 ELSE 2 + ABS(CHECKSUM(NEWID())) % 199999 END,
       DATEADD(MINUTE, -value % 500000, '2026-12-01'),
       10 + value % 900
FROM GENERATE_SERIES(1, 1000000);
INSERT dbo.Shipments WITH (TABLOCK)
SELECT value, value * 5, 1 + value % 10, CONCAT('TRK', RIGHT(CONCAT('0000000000', value), 10)),
       CASE WHEN value % 7 = 0 THEN 'DELIVERED' ELSE 'IN TRANSIT' END
FROM GENERATE_SERIES(1, 200000);
CREATE INDEX IX_Orders_CustomerID ON dbo.Orders (CustomerID);
CREATE UNIQUE INDEX UX_Shipments_TrackingCode ON dbo.Shipments (TrackingCode) INCLUDE (Status, OrderID);
CREATE INDEX IX_Shipments_OrderID ON dbo.Shipments (OrderID);
UPDATE STATISTICS dbo.Orders WITH FULLSCAN;
GO
CREATE OR ALTER PROCEDURE dbo.GetCustomerTotals @CustomerID int
AS
SET NOCOUNT ON;
SELECT COUNT(*) AS orders, SUM(Amount) AS amount, MAX(OrderDate) AS last_order
FROM dbo.Orders
WHERE CustomerID = @CustomerID;
GO
-- 150 on purpose: at 160, Parameter Sensitive Plan optimization can hide cause 2 (we test it later).
ALTER DATABASE Sales SET COMPATIBILITY_LEVEL = 150;
SELECT name, compatibility_level, collation_name FROM sys.databases WHERE name = N'Sales';
DBCC FREEPROCCACHE WITH NO_INFOMSGS;      -- LAB ONLY: start with an empty plan cache
