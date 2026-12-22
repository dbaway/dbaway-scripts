/* DBA Way #03 - Cause 3: who suspended it, what it does to the log, and the fix. Run on the PRIMARY.
   Minimum version: SQL Server 2014 (is_primary_replica).
   Read suspend_reason_desc BEFORE you resume:
     SUSPEND_FROM_USER            -> someone ran SUSPEND: resume it
     SUSPEND_FROM_APPLY / _REDO   -> an error on the secondary (often a full disk): fix that first, see its error log
     SUSPEND_FROM_PARTNER         -> after a forced failover: resuming DISCARDS log that never reached the new primary */
SELECT ar.replica_server_name         AS replica,
       rs.is_primary_replica          AS is_primary,
       rs.synchronization_state_desc  AS sync_state,
       rs.is_suspended                AS suspended,
       rs.suspend_reason_desc         AS reason
FROM sys.dm_hadr_database_replica_states AS rs
JOIN sys.availability_replicas AS ar ON ar.replica_id = rs.replica_id
WHERE rs.database_id = DB_ID(N'Sales');      -- no is_local filter: the flag can be on the primary's own row

SELECT name, log_reuse_wait_desc FROM sys.databases WHERE name = N'Sales';
GO
-- The fix, once the reason is solved. If the SECONDARY suspended it, run this on that secondary.
ALTER DATABASE Sales SET HADR RESUME;
GO
