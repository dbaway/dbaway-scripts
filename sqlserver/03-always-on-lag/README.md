# #03 - SQL Server Always On Lag: Find Why the Secondary Is Behind

Scripts for the DBA Way video on availability group lag: find where the log is stuck (send, network or redo), and fix three causes. Every script states its minimum SQL Server version.

> **Lab only:** `00_setup_primary.sql` drops and recreates a `Sales` database. Scripts 03, 04, 05 and 07 make the secondary fall behind on purpose. Never run them against production.

## Lab

Two SQL Server 2022 Developer containers with a read-scale availability group (`CLUSTER_TYPE = NONE`, SQL Server 2017+). It has no automatic failover: it is not a high availability setup.

```bash
docker network create aglab
for n in sql1 sql2; do
  docker run -d --name $n --hostname $n --network aglab -e ACCEPT_EULA=Y -e MSSQL_PID=Developer \
    -e MSSQL_ENABLE_HADR=1 -e MSSQL_SA_PASSWORD='<strong password>' mcr.microsoft.com/mssql/server:2022-latest
done
SA_PASSWORD='<strong password>' CERT_PASSWORD='<another one>' bash 00_endpoints.sh
```

Then run `00_setup_primary.sql` on sql1 and `00_setup_secondary.sql` on sql2.

Cause 2 needs a slow link. From the Docker host (Linux, root), limit sql1 to 20 Mbit/s, and remove the limit when you finish:

```bash
PID=$(docker inspect -f '{{.State.Pid}}' sql1)
nsenter -t $PID -n tc qdisc replace dev eth0 root tbf rate 20mbit burst 64kb latency 400ms
nsenter -t $PID -n tc qdisc del dev eth0 root
```

## Scripts

| # | Script | Run on | What it does |
|---|--------|--------|--------------|
| 01 | `01_diag_lag.sql` | primary | **Start here:** both queues, lag, commit gap and suspend reason per secondary |
| 02 | `02_diag_redo_blocked.sql` | secondary | Which session is blocking redo |
| 03 + 04 | `03_cause1_report_secondary.sql`, `04_cause1_ddl_primary.sql` | both | Cause 1: a long report blocks the redo of a schema change |
| 05 | `05_cause2_big_update.sql` | primary | Cause 2: one large statement over a slow link |
| 06 | `06_cause2_fix_paced_batches.sql` | primary | Fix for cause 2: batches that wait for the secondary |
| 07 | `07_cause3_suspend_primary.sql` | primary | Cause 3: data movement suspended |
| 08 | `08_cause3_diag_and_resume.sql` | primary | Who suspended it, the effect on the log, and `RESUME` |
| 09 | `09_alert_lag.sql` | primary | Prevention: one alert query for all three causes |
| 10 | `10_xe_redo_blocked.sql` | secondary | Prevention: past redo blocking from `AlwaysOn_health` |
| - | `lab_sampler.py` | host | Records the timelines used in the charts |

## Lab results

`sample-output/` has the real output (SQL Server 2022 CU28) and the per-second timelines (`*.csv`). `real_staleness_ms` is the age of the newest heartbeat row on the secondary.

| Case | Result |
|------|--------|
| Cause 1 | Data 29 s old with `log_send_queue_size` = 0 and `secondary_lag_seconds` = 0. Redo waits on `LCK_M_SCH_M`; caught up about 5 s after the report was killed |
| Cause 2, one statement | 2.7 s on the primary, 44 s behind on the secondary, send queue at 0 the whole time (`c2_timeline_single.csv`) |
| Cause 2, three times the load at 100 Mbit/s | Send queue jumps to about 600 MB, returns to 0 with the secondary still 47 s behind (`c2_timeline_queue_growth.csv`) |
| Cause 2, paced batches | Never more than 4 s behind; 104 s on the primary (`c2_timeline_batches.csv`) |
| Cause 3 | Send queue is `NULL`, the suspend flag is on the primary's own row, `log_reuse_wait_desc` = `AVAILABILITY_REPLICA` even after a log backup |

## Key points

- The send queue does not include log already handed to the network. SQL Server 2022 allows up to 7,168 messages per database in flight ([flow control gates](https://learn.microsoft.com/en-us/sql/database-engine/availability-groups/windows/monitor-performance-for-always-on-availability-groups)).
- `secondary_lag_seconds` measures hardening, not redo. In this lab it also climbed by several seconds on a healthy replica with little traffic.
- The commit gap (`last_commit_time` on both sides) followed the real delay in all three cases. After an idle period it jumps on the first commit: alert on two readings in a row.
- A threshold such as `log_send_queue_size > x` never fires when the value is `NULL`.
- Synchronous commit waits for hardening only: readers on the secondary can still see old rows.
- After a forced failover, `RESUME` on the old primary discards the log that never reached the new one.
- Readable secondaries require Enterprise edition.
