/* Cause LOG_BACKUP: take a log backup. COMPRESSION: Standard/Enterprise/Developer 2008 R2+ (remove on Express) */
BACKUP LOG Sales TO DISK = N'/var/opt/mssql/data/Sales_log_01.trn' WITH INIT, COMPRESSION, CHECKSUM;
