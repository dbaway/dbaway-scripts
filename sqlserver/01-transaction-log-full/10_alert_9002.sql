/* Prevention: SQL Server Agent alert for error 9002 (not available on Express).
   Requires an existing operator with Database Mail configured. Not executed in the lab. */
EXEC msdb.dbo.sp_add_alert
     @name = N'Log full - error 9002',
     @message_id = 9002,
     @severity = 0,
     @include_event_description_in = 1;   -- 1 = email
EXEC msdb.dbo.sp_add_notification
     @alert_name = N'Log full - error 9002',
     @operator_name = N'DBA Team',        -- change to your operator
     @notification_method = 1;
