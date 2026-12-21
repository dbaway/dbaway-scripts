/* Cause 2 - key lookup deadlock. Reader: seek on IX_Orders_CustomerID + key lookup into PK_Orders.
   Loops for ~30 s. Run together with 05_cause2_writer.sql. LAB ONLY. All supported versions. */
USE Sales; SET NOCOUNT ON;
DECLARE @end datetime2 = DATEADD(SECOND, 30, SYSDATETIME()), @s varchar(10), @a decimal(12,2), @dl int = 0;
WHILE SYSDATETIME() < @end
BEGIN
    BEGIN TRY
        SELECT @s = Status, @a = Amount FROM dbo.Orders WHERE CustomerID = 7920;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() = 1205 BEGIN SET @dl += 1; IF @dl = 1 PRINT ERROR_MESSAGE(); END
        ELSE THROW;
    END CATCH;
END;
PRINT CONCAT('reader deadlocks: ', @dl);
