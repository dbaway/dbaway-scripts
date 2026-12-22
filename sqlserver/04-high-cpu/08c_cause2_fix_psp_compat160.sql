-- Cause 2, permanent fix C: Parameter Sensitive Plan optimization. SQL Server 2022+ with compatibility level 160.
-- Changing the level affects EVERY query in the database: test the workload with Query Store first.
ALTER DATABASE Sales SET COMPATIBILITY_LEVEL = 160;
