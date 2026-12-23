-- LAB ONLY: drops and recreates the Sales database.
-- Minimum version: SQL Server 2022 (GENERATE_SERIES). 1,000,000 orders, no indexes: the table starts as a heap.
IF DB_ID('Sales') IS NOT NULL
BEGIN
    ALTER DATABASE Sales SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Sales;
END;
CREATE DATABASE Sales;
GO
ALTER DATABASE Sales SET RECOVERY SIMPLE;
GO
USE Sales;
CREATE TABLE dbo.Orders
(
    OrderID    int           NOT NULL,
    CustomerID int           NOT NULL,   -- 50,000 customers, 20 orders each
    OrderDate  datetime2(0)  NOT NULL,
    Status     char(1)       NOT NULL,
    Total      decimal(10,2) NOT NULL,
    Notes      char(120)     NOT NULL
);

INSERT dbo.Orders WITH (TABLOCK)
SELECT value,
       (value * CAST(7919 AS bigint)) % 50000 + 1,
       DATEADD(second, value * 63, '2024-01-01'),
       CASE WHEN value % 50 = 0 THEN 'P' ELSE 'C' END,
       (value * CAST(37 AS bigint)) % 90000 / 100.0 + 5,
       'x'
FROM GENERATE_SERIES(1, 1000000)
ORDER BY value;
GO
