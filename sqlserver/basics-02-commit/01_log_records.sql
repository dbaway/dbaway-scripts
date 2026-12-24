-- LAB ONLY. Minimum version: SQL Server 2016. fn_dblog is undocumented. Log records of one small UPDATE
USE Sales; SET NOCOUNT ON; CHECKPOINT;
UPDATE dbo.Stock SET Qty='STOCK-09' WHERE ProductID=7;
SELECT [Current LSN],Operation,Context,[Log Record Length],[Transaction ID] FROM sys.fn_dblog(NULL,NULL)
WHERE [Transaction ID] IN (SELECT [Transaction ID] FROM sys.fn_dblog(NULL,NULL) WHERE Operation='LOP_MODIFY_ROW' AND AllocUnitName LIKE 'dbo.Stock%') ORDER BY [Current LSN];
UPDATE dbo.Stock SET Qty='STOCK-10' WHERE ProductID=7; CHECKPOINT;
