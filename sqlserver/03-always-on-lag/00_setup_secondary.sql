/* DBA Way #03 - Run on the SECONDARY (sql2) right after 00_setup_primary.sql.
   Minimum version: SQL Server 2017. LAB ONLY. Automatic seeding copies the Sales database. */
ALTER AVAILABILITY GROUP ag_sales JOIN WITH (CLUSTER_TYPE = NONE);
ALTER AVAILABILITY GROUP ag_sales GRANT CREATE ANY DATABASE;
GO
