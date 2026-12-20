/* Session 1: open transaction without commit (simulates a forgotten BEGIN TRAN) */
USE Sales;
BEGIN TRAN;
UPDATE dbo.Orders SET Payload = 'locked' WHERE OrderID = 1;
WAITFOR DELAY '00:04:00';   -- keeps the transaction open for 4 minutes
ROLLBACK;
