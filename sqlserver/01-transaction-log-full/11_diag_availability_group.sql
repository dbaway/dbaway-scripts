/* Cause AVAILABILITY_REPLICA: state and queues of each replica for the database.
   SQL Server 2012+. Not reproduced in the lab (needs a second node). Replace the database name. */
SELECT ag.name AS ag_name, ar.replica_server_name, drs.synchronization_state_desc,
       drs.is_suspended, drs.suspend_reason_desc,
       drs.log_send_queue_size AS send_queue_kb,
       drs.redo_queue_size     AS redo_queue_kb
FROM sys.dm_hadr_database_replica_states AS drs
JOIN sys.availability_replicas AS ar ON ar.replica_id = drs.replica_id
JOIN sys.availability_groups   AS ag ON ag.group_id   = drs.group_id
WHERE drs.database_id = DB_ID(N'Sales');
