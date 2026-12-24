-- LAB ONLY. Minimum version: SQL Server 2016. 1,000 rows on 1,000 different pages: dirty pages vs log written
USE Sales; SET NOCOUNT ON; CHECKPOINT;
DECLARE @b bigint,@w bigint,@b2 bigint,@w2 bigint;
SELECT @b=num_of_bytes_written,@w=num_of_writes FROM sys.dm_io_virtual_file_stats(DB_ID(),2);
BEGIN TRAN;
UPDATE dbo.Orders SET Status='S' WHERE OrderID%1000=500;
SELECT 'log used by the transaction (bytes)' AS what,d.database_transaction_log_bytes_used,d.database_transaction_log_record_count FROM sys.dm_tran_database_transactions d JOIN sys.dm_tran_current_transaction c ON c.transaction_id=d.transaction_id WHERE database_id=DB_ID();
COMMIT;
SELECT @b2=num_of_bytes_written,@w2=num_of_writes FROM sys.dm_io_virtual_file_stats(DB_ID(),2);
SELECT 'log file' AS what,@b2-@b AS bytes_written,@w2-@w AS writes;
SELECT 'dirty Orders data pages' AS what,COUNT(*) AS pages,COUNT(*)*8 AS KB FROM sys.dm_os_buffer_descriptors b JOIN sys.allocation_units a ON a.allocation_unit_id=b.allocation_unit_id JOIN sys.partitions p ON p.hobt_id=a.container_id WHERE b.database_id=DB_ID() AND b.is_modified=1 AND p.object_id=OBJECT_ID('dbo.Orders') AND b.page_type='DATA_PAGE';
