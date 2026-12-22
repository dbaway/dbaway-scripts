/* DBA Way #03 - Cause 3: data movement suspended. Run on the PRIMARY.
   Minimum version: SQL Server 2012. LAB ONLY.
   SUSPEND on the primary stops data movement to ALL secondaries of this database.
   While it is suspended the primary keeps every log record: log backups do not free the log. */
ALTER DATABASE Sales SET HADR SUSPEND;
GO
