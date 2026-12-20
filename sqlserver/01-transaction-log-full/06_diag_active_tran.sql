/* Oldest active transaction: DBCC OPENTRAN (all versions); DMVs: 2005+ */
SET NOCOUNT ON;
DBCC OPENTRAN (N'Sales');
SELECT st.session_id, s.login_name, s.host_name, s.program_name,
       dt.database_transaction_begin_time,
       CAST(dt.database_transaction_log_bytes_used / 1048576.0 AS decimal(10,2)) AS log_mb
FROM sys.dm_tran_database_transactions AS dt
JOIN sys.dm_tran_session_transactions AS st ON st.transaction_id = dt.transaction_id
JOIN sys.dm_exec_sessions AS s ON s.session_id = st.session_id
WHERE dt.database_id = DB_ID(N'Sales')
ORDER BY dt.database_transaction_begin_time;
