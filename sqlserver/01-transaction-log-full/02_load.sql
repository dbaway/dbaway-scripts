/* Committed batch load until the log fills up (lab only) */
SET NOCOUNT ON;
USE Sales;
DECLARE @i int = 0;
WHILE @i < 2000
BEGIN
    INSERT dbo.Orders (Payload) SELECT TOP (500) 'x' FROM sys.all_objects;
    SET @i += 1;
END;
