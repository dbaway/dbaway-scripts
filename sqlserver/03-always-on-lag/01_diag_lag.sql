/* DBA Way #03 - Start here. Run on the PRIMARY: one row per secondary database.
   Minimum version: SQL Server 2014 (secondary_lag_seconds: 2016+, remove that line on 2014).
   Permission: VIEW SERVER STATE (2022+: VIEW SERVER PERFORMANCE STATE).
   NULL in send_queue_mb means the primary is not sending at all: that is worse than a high number.
   Two queues, two different problems:
     send queue = log not sent yet     -> data you lose in a forced failover (RPO)
     redo queue = log not applied yet  -> stale reads and a slower failover (RTO) */
SELECT ar.replica_server_name                  AS replica,
       DB_NAME(rs.database_id)                 AS db,
       rs.synchronization_state_desc           AS sync_state,
       COALESCE(rs.suspend_reason_desc, p.suspend_reason_desc) AS suspended,  -- primary OR secondary side
       rs.log_send_queue_size / 1024           AS send_queue_mb,
       rs.redo_queue_size / 1024               AS redo_queue_mb,
       rs.redo_rate / 1024                     AS redo_mb_s,
       rs.secondary_lag_seconds                AS lag_s,        -- 2016+
       DATEDIFF(SECOND, rs.last_commit_time, p.last_commit_time) AS commit_gap_s
FROM sys.dm_hadr_database_replica_states AS rs
JOIN sys.availability_replicas AS ar
  ON ar.replica_id = rs.replica_id
JOIN sys.dm_hadr_database_replica_states AS p
  ON p.group_database_id = rs.group_database_id
 AND p.is_primary_replica = 1                  -- is_primary_replica: 2014+
WHERE rs.is_local = 0
ORDER BY rs.log_send_queue_size + rs.redo_queue_size DESC;
