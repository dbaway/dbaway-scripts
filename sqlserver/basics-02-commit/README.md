# SQL Server COMMIT: what it really promises

Scripts and lab for DBA Way **SQL Server Basics, episode 2**. The same sale (10 becomes 9) runs six times, and SQL Server is killed at a different moment each time. Every script states its minimum SQL Server version.

> **Lab only:** `00_setup.sql` drops and recreates a `Sales` database, and `crash_tests.sh` kills the server and removes its log file. Never run them against production. `04_log_latency.sql` is read only and safe to run on your own server.

## Lab

The crash tests need these exact names (container `c2lab`, volume `c2data`, port 14333), root on the Docker host and `pip install pymssql`.

```bash
export LAB_SA_PASSWORD='<strong password>'
docker run -d --name c2lab -p 14333:1433 -v c2data:/var/opt/mssql -e ACCEPT_EULA=Y -e MSSQL_PID=Developer \
  -e MSSQL_SA_PASSWORD="$LAB_SA_PASSWORD" mcr.microsoft.com/mssql/server:2022-latest
docker exec -i c2lab /opt/mssql-tools18/bin/sqlcmd -C -I -S localhost -U sa -P "$LAB_SA_PASSWORD" < 00_setup.sql
bash crash_tests.sh
```

## The six runs

| Run | Killed when | The client got | After restart |
|-----|-------------|----------------|---------------|
| 1 | Changed in memory, no COMMIT | | 10 |
| 2 | No COMMIT, but a checkpoint had written the page | | 10 (rolled back) |
| 3 | COMMIT in the log, answer not delivered | An error | 9 |
| 4 | After the client was told it was done | Done | 9 (5 of 5) |
| 5 | Same, with delayed durability | Done | 10 (5 of 5) |
| 6 | After COMMIT, then the log file is removed | Done | Database does not open (error 945). With the log back: 9 |

## Scripts

| # | Script | What it shows | In our lab |
|---|--------|---------------|------------|
| 00 | `00_setup.sql` | Creates the database (SQL Server 2022+) | |
| 01 | `01_log_records.sql` | Log records of one small UPDATE | |
| 02 | `02_log_vs_pages.sql` | 1,000 rows on 1,000 pages: data pages vs log | 8,000 KB vs 124 KB in 3 writes |
| 03 | `03_commit_per_row.sql` | 10,000 inserts: COMMIT per row, one COMMIT, delayed durability | 4.9 to 5.6 s, 0.1 s, 0.15 s |
| 04 | `04_log_latency.sql` | Average write time of each log file | 0.24 ms |
| | `crash_tests.sh`, `crash_client.py` | The six runs. Runs 3 to 5 use a client outside the container, so it survives the crash | |

Times depend on your disk. The lab kills the process; it does not cut the power.

## Key points

- A normal COMMIT waits until its log record is on disk. It does not wait for the data file.
- The data file can be ahead of the truth (run 2) or behind it (run 4). Recovery uses the log to undo or redo.
- A lost connection during COMMIT does not tell you if the transaction was saved. Check before you retry.
- Delayed durability (SQL Server 2014+, disabled by default) can lose transactions the client was told were done, also in a planned restart. With `DELAYED_DURABILITY = DISABLED` on the database, the option on the COMMIT is ignored.
- Never delete a log file to free space.
- `04_log_latency.sql` needs `VIEW SERVER STATE` (`VIEW SERVER PERFORMANCE STATE` on SQL Server 2022).

Real output of every script is in [`sample-output/`](sample-output).
