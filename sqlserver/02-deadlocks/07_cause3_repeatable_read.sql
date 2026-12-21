/* Cause 3 - lock conversion (read, check, update) under REPEATABLE READ.
   Run this same script in two sessions within 5 seconds. LAB ONLY. All supported versions. */
USE Sales; SET NOCOUNT ON;
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
DECLARE @stock int, @qty int = 5;
BEGIN TRAN;
    SELECT @stock = Stock FROM dbo.Products WHERE ProductID = 42;   -- S lock kept until commit
    WAITFOR DELAY '00:00:05';
    IF @stock >= @qty
        UPDATE dbo.Products SET Stock = Stock - @qty WHERE ProductID = 42;   -- needs X: S -> X conversion
COMMIT;
PRINT CONCAT('committed, stock read = ', @stock);
