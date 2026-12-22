/* DBA Way #03 - Cause 1, step 2. Run on the PRIMARY while the report runs on the secondary.
   Minimum version: SQL Server 2012. LAB ONLY.
   Commits instantly on the primary. Redo of this DDL needs a Sch-M lock on the secondary. */
USE Sales;
ALTER TABLE dbo.Orders ADD Channel varchar(10) NULL;
