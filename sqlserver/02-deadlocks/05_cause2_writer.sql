/* Cause 2 - key lookup deadlock. Writer: updates the clustered row first, then the nonclustered key (CustomerID).
   Loops for ~30 s. LAB ONLY. All supported versions. */
USE Sales; SET NOCOUNT ON;
DECLARE @end datetime2 = DATEADD(SECOND, 30, SYSDATETIME()), @dl int = 0;
WHILE SYSDATETIME() < @end
BEGIN
    BEGIN TRY
        -- moves order 1 between customer 7920 and 7921 and changes its Amount
        UPDATE dbo.Orders SET CustomerID = 15841 - CustomerID, Amount = Amount + 1 WHERE OrderID = 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() = 1205 SET @dl += 1; ELSE THROW;
    END CATCH;
END;
PRINT CONCAT('writer deadlocks: ', @dl);
