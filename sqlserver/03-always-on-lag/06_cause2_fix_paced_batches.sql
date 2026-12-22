/* DBA Way #03 - Cause 2, fix: the same change in batches, and each batch waits for the secondary to catch up.
   Run on the PRIMARY. Minimum version: SQL Server 2014 (is_primary_replica).
   It paces on last_commit_time, not on log_send_queue_size: the queue can read 0 while log is still in flight.
   Suspended or disconnected replicas are skipped, otherwise the loop would wait forever.
   Batches commit one by one: a failure in the middle leaves the change partially applied, so make it restartable. */
USE Sales;
SET NOCOUNT ON;
DECLARE @from int = 1, @batch int = 20000, @max int = (SELECT MAX(OrderID) FROM dbo.Orders), @mark datetime;
WHILE @from <= @max
BEGIN
    UPDATE dbo.Orders
       SET Notes = CONVERT(char(200), CONCAT(NEWID(), NEWID(), NEWID(), NEWID(), NEWID()))
     WHERE OrderID BETWEEN @from AND @from + @batch - 1;
    SET @from += @batch;

    SELECT @mark = last_commit_time                     -- commit time of the batch, on the primary
    FROM sys.dm_hadr_database_replica_states
    WHERE database_id = DB_ID() AND is_primary_replica = 1;

    WHILE EXISTS (SELECT 1                              -- wait until every healthy secondary has it
                  FROM sys.dm_hadr_database_replica_states
                  WHERE database_id = DB_ID() AND is_primary_replica = 0 AND is_suspended = 0
                    AND synchronization_state_desc <> N'NOT SYNCHRONIZING'
                    AND last_commit_time < @mark)
        WAITFOR DELAY '00:00:00.200';
END;
