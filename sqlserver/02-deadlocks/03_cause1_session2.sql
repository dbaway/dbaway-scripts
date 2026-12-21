/* Cause 1 - inverted access order. Session 2: Customers, then Orders. LAB ONLY. All supported versions. */
USE Sales; SET NOCOUNT ON;
BEGIN TRAN;
    UPDATE dbo.Customers SET Balance = Balance + 100   WHERE CustomerID = 7920;
    WAITFOR DELAY '00:00:05';
    UPDATE dbo.Orders    SET Status  = 'SHIPPED'       WHERE OrderID    = 1;
COMMIT;
PRINT 'session 2 committed';
