/* DBA Way #01 - Lab: SQL Server transaction log full (error 9002)
   Minimum version: SQL Server 2012 (sys.dm_db_log_space_usage). Tested on SQL Server 2022 CU28 Developer (Linux).
   LAB ONLY: the log is capped at 64 MB to force the error. Do not run in production. */
SET NOCOUNT ON;
IF DB_ID(N'Sales') IS NOT NULL
BEGIN
    ALTER DATABASE Sales SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Sales;
END;
CREATE DATABASE Sales
ON PRIMARY (NAME = N'Sales',     FILENAME = N'/var/opt/mssql/data/Sales.mdf', SIZE = 256MB, FILEGROWTH = 64MB)
LOG ON     (NAME = N'Sales_log', FILENAME = N'/var/opt/mssql/data/Sales_log.ldf', SIZE = 16MB, MAXSIZE = 64MB, FILEGROWTH = 16MB);
ALTER DATABASE Sales SET RECOVERY FULL;
GO
USE Sales;
CREATE TABLE dbo.Orders (
    OrderID   int IDENTITY PRIMARY KEY,
    CreatedAt datetime2 NOT NULL DEFAULT SYSUTCDATETIME(),
    Payload   char(800) NOT NULL DEFAULT 'x');
GO
-- Without a full backup the database behaves as "pseudo-SIMPLE". This backup starts the real log chain.
BACKUP DATABASE Sales TO DISK = N'/var/opt/mssql/data/Sales_full.bak' WITH INIT, COMPRESSION;
GO
