# #01 - SQL Server Transaction Log Full (Error 9002)

Scripts for the DBA Way video on error 9002. Every script states its minimum SQL Server version.

> **Lab only:** `00_setup.sql` creates a `Sales` database with a log capped at 64 MB to force the error. Scripts 02, 04 and 05 generate load on purpose. Never run them against production.

## Lab

SQL Server 2022 Developer in Docker (Developer edition is free for development and testing only):

```bash
docker run -d --name sql2022 -e ACCEPT_EULA=Y -e MSSQL_PID=Developer \
  -e MSSQL_SA_PASSWORD='<strong password>' -p 1433:1433 \
  mcr.microsoft.com/mssql/server:2022-latest
```

## Scripts

| # | Script | What it does |
|---|--------|--------------|
| 00 | `00_setup.sql` | Creates the lab database (FULL recovery, 64 MB log cap) and a full backup |
| 01 | `01_diag.sql` | **Start here:** `log_reuse_wait_desc` + log space used |
| 02 | `02_load.sql` | Fills the log -> error 9002 due to `LOG_BACKUP` |
| 03 | `03_fix_log_backup.sql` | Fix for `LOG_BACKUP`: log backup |
| 04 | `04_open_tran.sql` | Session 1: forgotten open transaction |
| 05 | `05_load_with_log_backups.sql` | Session 2: load with log backups -> still 9002, due to `ACTIVE_TRANSACTION` |
| 06 | `06_diag_active_tran.sql` | Find the oldest active transaction (`DBCC OPENTRAN` + DMVs) |
| 07 | `07_emergency_and_shrink.sql` | Emergency: second log file on another volume |
| 08 | `08_cleanup_shrink.sql` | Remove the emergency file, shrink to a target, count VLFs |
| 09 | `09_shrink_retry.sql` | Shrink blocked by the active VLF at the end: log backup + retry |
| 10 | `10_alert_9002.sql` | Prevention: Agent alert for error 9002 |
| 11 | `11_diag_availability_group.sql` | Diagnosis for `AVAILABILITY_REPLICA` (not reproduced in the lab) |

`sample-output/` contains the real output from the lab run on SQL Server 2022 CU28.

## Key points

- Ask `log_reuse_wait_desc`, not the file size.
- Switching to SIMPLE breaks the log backup chain (and is not allowed for databases in an availability group).
- `KILL` on a long transaction triggers a rollback that can take as long as the transaction itself.
- `sp_repldone` discards changes subscribers never received: last resort only.
- Shrink once, to a planned size, after fixing the cause.
