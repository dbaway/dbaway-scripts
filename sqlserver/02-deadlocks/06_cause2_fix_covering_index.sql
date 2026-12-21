/* Cause 2 - fix: covering index, so the reader never touches the clustered index.
   INCLUDE: SQL Server 2005+. ONLINE = ON requires Enterprise edition (or Developer in a lab):
   on Standard, building the index takes a schema-modification lock that blocks the table. */
USE Sales; SET NOCOUNT ON;
CREATE NONCLUSTERED INDEX IX_Orders_CustomerID
    ON dbo.Orders (CustomerID)
    INCLUDE (Status, Amount)
    WITH (DROP_EXISTING = ON, ONLINE = ON);
