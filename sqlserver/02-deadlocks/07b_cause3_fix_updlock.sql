/* Cause 3 - fix: take an update lock when you read. U is compatible with S, but not with another U,
   so the second session waits at the SELECT instead of deadlocking at the UPDATE.
   UPDLOCK / HOLDLOCK hints: all supported versions. Run in two sessions within 5 seconds. */
USE Sales; SET NOCOUNT ON;
DECLARE @stock int, @qty int = 5;
BEGIN TRAN;
    SELECT @stock = Stock FROM dbo.Products WITH (UPDLOCK, HOLDLOCK) WHERE ProductID = 42;
    WAITFOR DELAY '00:00:05';
    IF @stock >= @qty
        UPDATE dbo.Products SET Stock = Stock - @qty WHERE ProductID = 42;
COMMIT;
PRINT CONCAT('committed, stock read = ', @stock);
-- Alternative without a read: one atomic statement
-- UPDATE dbo.Products SET Stock = Stock - @qty WHERE ProductID = 42 AND Stock >= @qty;
