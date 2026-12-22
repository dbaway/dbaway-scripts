/* DBA Way #03 - Lab: Always On lag. Run on the PRIMARY (sql1).
   Minimum version: SQL Server 2017 (CLUSTER_TYPE = NONE). Tested on SQL Server 2022 CU28 Developer (Linux).
   Readable secondary (SECONDARY_ROLE ALLOW_CONNECTIONS = ALL): Enterprise edition (Developer in a lab).
   CLUSTER_TYPE = NONE is a read-scale group: no automatic failover, not high availability. Lab use only.
   LAB ONLY: drops and recreates the Sales database. Needs a mirroring endpoint on both nodes (see README). */
USE master;
SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM sys.availability_groups WHERE name = N'ag_sales') DROP AVAILABILITY GROUP ag_sales;
IF DB_ID(N'Sales') IS NOT NULL DROP DATABASE Sales;
GO
CREATE DATABASE Sales;
ALTER DATABASE Sales SET RECOVERY FULL;
ALTER DATABASE Sales MODIFY FILE (NAME = N'Sales',     SIZE = 1GB, FILEGROWTH = 256MB);
ALTER DATABASE Sales MODIFY FILE (NAME = N'Sales_log', SIZE = 1GB, FILEGROWTH = 256MB);
GO
USE Sales;
CREATE TABLE dbo.Orders (
    OrderID    int           NOT NULL CONSTRAINT PK_Orders PRIMARY KEY,
    CustomerID int           NOT NULL,
    Status     varchar(10)   NOT NULL DEFAULT 'NEW',
    Amount     decimal(12,2) NOT NULL,
    Notes      char(200)     NOT NULL DEFAULT '');
CREATE TABLE dbo.Heartbeat (ID int IDENTITY PRIMARY KEY, WrittenAt datetime2(3) NOT NULL DEFAULT SYSUTCDATETIME());
WITH n AS (SELECT TOP (500000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS i
           FROM sys.all_objects a CROSS JOIN sys.all_objects b)
INSERT dbo.Orders (OrderID, CustomerID, Amount)
SELECT i, 1 + (i * 79) % 50000, (i % 500) + 0.99 FROM n;
GO
BACKUP DATABASE Sales TO DISK = N'NUL';   -- lab only: starts the log chain required by the AG
GO
USE master;
GO
CREATE AVAILABILITY GROUP ag_sales
WITH (CLUSTER_TYPE = NONE)
FOR DATABASE Sales
REPLICA ON
    N'sql1' WITH (ENDPOINT_URL = N'tcp://sql1:5022', AVAILABILITY_MODE = ASYNCHRONOUS_COMMIT,
                  FAILOVER_MODE = MANUAL, SEEDING_MODE = AUTOMATIC,
                  SECONDARY_ROLE (ALLOW_CONNECTIONS = ALL)),
    N'sql2' WITH (ENDPOINT_URL = N'tcp://sql2:5022', AVAILABILITY_MODE = ASYNCHRONOUS_COMMIT,
                  FAILOVER_MODE = MANUAL, SEEDING_MODE = AUTOMATIC,
                  SECONDARY_ROLE (ALLOW_CONNECTIONS = ALL));
GO
