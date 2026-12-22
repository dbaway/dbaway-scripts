-- Cause 2, permanent fix A: one index that is good for every customer. SQL Server 2005+
-- ONLINE = ON needs Enterprise (or Developer). Without it, writes to the table are blocked during the build.
-- Costs disk space, log and extra work on every write to these columns.
USE Sales;
CREATE INDEX IX_Orders_CustomerID ON dbo.Orders (CustomerID) INCLUDE (Amount, OrderDate)
WITH (DROP_EXISTING = ON, ONLINE = ON);
