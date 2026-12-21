/* Prevention 3 - bounded retry on error 1205 with a short random delay.
   TRY/CATCH: SQL Server 2005+. THROW: SQL Server 2012+. Replace the body with your transaction. */
USE Sales; SET NOCOUNT ON;
DECLARE @try int = 1, @max int = 3, @delay char(12);
WHILE 1 = 1
BEGIN
    BEGIN TRY
        BEGIN TRAN;
            UPDATE dbo.Orders    SET Status  = 'PAID'        WHERE OrderID    = 1;
            UPDATE dbo.Customers SET Balance = Balance - 100 WHERE CustomerID = 7920;
        COMMIT;
        BREAK;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        IF ERROR_NUMBER() = 1205 AND @try < @max
        BEGIN
            SET @try += 1;
            SET @delay = CONCAT('00:00:00.', RIGHT(CONCAT('00', ABS(CHECKSUM(NEWID())) % 500 + 100), 3));  -- 100-599 ms
            WAITFOR DELAY @delay;
        END
        ELSE THROW;   -- not a deadlock, or out of retries: fail loudly
    END CATCH;
END;
