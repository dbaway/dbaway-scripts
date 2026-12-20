/* Session 2: load with frequent log backups. It still fills up: the open transaction holds the log. */
SET NOCOUNT ON;
USE Sales;
DECLARE @i int = 0, @f nvarchar(200);
WHILE @i < 200
BEGIN
    INSERT dbo.Orders (Payload) SELECT TOP (500) 'x' FROM sys.all_objects;
    IF @i % 10 = 0
    BEGIN
        SET @f = N'/var/opt/mssql/data/Sales_log_loop.trn';
        BACKUP LOG Sales TO DISK = @f WITH INIT, COMPRESSION;
    END;
    SET @i += 1;
END;
