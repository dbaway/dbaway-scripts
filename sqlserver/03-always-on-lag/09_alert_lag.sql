/* DBA Way #03 - Prevention: one alert query. Schedule it every minute on the PRIMARY (SQL Server Agent).
   Minimum version: SQL Server 2014 (is_primary_replica).
   Returns a row only when a secondary needs attention. Set both limits from your own RPO.
   After an idle period the first commit makes the gap look large until the secondary reports back:
   alert on two readings in a row, or write a heartbeat row every few seconds.
   The commit gap normally reads a few seconds even on a healthy, busy asynchronous replica. */
DECLARE @max_gap_s int = 30, @max_queue_mb int = 1024;

SELECT ar.replica_server_name                                    AS replica,
       DB_NAME(rs.database_id)                                   AS db,
       rs.synchronization_state_desc                             AS sync_state,
       COALESCE(rs.suspend_reason_desc, p.suspend_reason_desc)   AS suspend_reason,
       DATEDIFF(SECOND, rs.last_commit_time, p.last_commit_time) AS commit_gap_s,
       rs.log_send_queue_size / 1024                             AS send_queue_mb,
       rs.redo_queue_size / 1024                                 AS redo_queue_mb
FROM sys.dm_hadr_database_replica_states AS rs
JOIN sys.availability_replicas AS ar
  ON ar.replica_id = rs.replica_id
JOIN sys.dm_hadr_database_replica_states AS p
  ON p.group_database_id = rs.group_database_id
 AND p.is_primary_replica = 1
WHERE rs.is_primary_replica = 0
  AND (   rs.is_suspended = 1 OR p.is_suspended = 1
       OR rs.synchronization_state_desc = N'NOT SYNCHRONIZING'
       OR DATEDIFF(SECOND, rs.last_commit_time, p.last_commit_time) > @max_gap_s
       OR rs.log_send_queue_size IS NULL                -- the primary is not sending
       OR (rs.log_send_queue_size + rs.redo_queue_size) / 1024 > @max_queue_mb);
