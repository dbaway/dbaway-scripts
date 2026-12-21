/* Cause 1 - inverted access order. Session 1: Orders, then Customers.
   Run together with 03_cause1_session2.sql (within 5 seconds). LAB ONLY. All supported versions. */
USE Sales; SET NOCOUNT ON;
BEGIN TRAN;
    UPDATE dbo.Orders    SET Status  = 'PAID'          WHERE OrderID    = 1;
    WAITFOR DELAY '00:00:05';
    UPDATE dbo.Customers SET Balance = Balance - 100   WHERE CustomerID = 7920;
COMMIT;
PRINT 'session 1 committed';
