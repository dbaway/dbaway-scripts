# #02 - SQL Server Deadlocks (Error 1205)

Scripts for the DBA Way video on deadlocks: read the deadlock graph and fix three classic causes. Every script states its minimum SQL Server version.

> **Lab only:** `00_setup.sql` drops and recreates a `Sales` database. Scripts 02 to 05 and 07 create deadlocks on purpose. Never run them against production.

## Lab

SQL Server 2022 Developer in Docker (Developer edition is free for development and testing only):

```bash
docker run -d --name sql2022 -e ACCEPT_EULA=Y -e MSSQL_PID=Developer \
  -e MSSQL_SA_PASSWORD='<strong password>' -p 1433:1433 \
  mcr.microsoft.com/mssql/server:2022-latest
```

`sqlcmd` runs with `QUOTED_IDENTIFIER OFF` by default; the XML scripts set it ON (or use `sqlcmd -I`).
`system_health` flushes its file target with up to ~2 minutes of latency: wait before reading a fresh deadlock.

## Scripts

| # | Script | What it does |
|---|--------|--------------|
| 00 | `00_setup.sql` | Lab database: Customers (50k), Orders (200k, narrow index on CustomerID), Products |
| 01 | `01_diag_system_health.sql` | **Start here:** every deadlock graph captured by `system_health` (2012+) |
| 01b | `01b_graph_summary.sql` | Latest deadlock as two tables: processes (victim, isolation, wait) and resources (owner / waiter) |
| 02 + 03 | `02_cause1_session1.sql`, `03_cause1_session2.sql` | Cause 1: two transactions touching Orders and Customers in opposite order |
| 04 + 05 | `04_cause2_reader.sql`, `05_cause2_writer.sql` | Cause 2: key lookup deadlock between a reader and a writer on one table |
| 06 | `06_cause2_fix_covering_index.sql` | Fix for cause 2: covering index (`INCLUDE`), no more lookup |
| 07 | `07_cause3_repeatable_read.sql` | Cause 3: S -> X lock conversion (read, check, update) under REPEATABLE READ |
| 07b | `07b_cause3_fix_updlock.sql` | Fix for cause 3: `UPDLOCK` on the read (or one atomic UPDATE) |
| 08 | `08_xe_session.sql` | Prevention: dedicated Extended Events session that keeps deadlock graphs |
| 09 | `09_monitor_counter.sql` | Prevention: `Number of Deadlocks/sec` (cumulative: alert on the delta) |
| 10 | `10_retry_pattern.sql` | Prevention: bounded retry on 1205 with a random delay (THROW: 2012+) |

`sample-output/` contains the real output from the lab run on SQL Server 2022 CU28, including the three deadlock graphs (`*.xdl`, open them in SSMS).

## Lab results

| Case | Result |
|------|--------|
| Cause 1 | Session 2 chosen as victim (Msg 1205). Graph: X key locks on `PK_Orders` and `PK_Customers` |
| Cause 2 | 180 deadlocks in 30 s, the reader always the victim. Graph: one table, two indexes (`PK_Orders`, `IX_Orders_CustomerID`) |
| Cause 2 + fix | Plan loses the key lookup; 0 deadlocks in 30 s |
| Cause 3 | One session chosen as victim. Graph: one key, both own S, both wait to convert to X |
| Cause 3 + fix | No deadlock: the second session waits and reads the committed value (995 -> 990) |

## Key points

- The deadlock graph is already in `system_health` (2012+). Read it before changing anything.
- Say the sentence: process A owns this and waits for that; process B owns that and waits for this.
- NOLOCK cannot fix writer vs writer deadlocks and returns dirty, missing or duplicated rows.
- READ_COMMITTED_SNAPSHOT removes reader vs writer deadlocks only. It changes what readers see, adds version store load in tempdb, and enabling it needs exclusive access (or `WITH ROLLBACK IMMEDIATE`, which kills open sessions).
- `ONLINE = ON` index builds require Enterprise edition.
