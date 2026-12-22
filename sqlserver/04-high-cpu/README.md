# SQL Server high CPU: find what is really using it

Scripts and lab for DBA Way video #04. A server at 100% CPU for three different reasons, found with one query and fixed while the load is running. Every script states its minimum SQL Server version.

> **Lab only:** `00_setup.sql` drops and recreates a `Sales` database. `05_cause2_plan_flip.sql` and `lab_load.py` create the problem on purpose. Never run them against production.

## Lab

One SQL Server 2022 Developer container limited to 2 CPUs. The load runs on the same host, on other CPUs.

```bash
docker run -d --name sqlcpu --cpuset-cpus=0,1 -m 8g -p 1433:1433 -e ACCEPT_EULA=Y -e MSSQL_PID=Developer \
  -e MSSQL_SA_PASSWORD='<strong password>' mcr.microsoft.com/mssql/server:2022-latest
pip install pyodbc            # plus the Microsoft ODBC Driver 18
export SA_PASSWORD='<strong password>'
# run 00_setup.sql, then one case at a time (seconds=action):
taskset -c 2,3 python3 lab_load.py convert 36 c1.csv 20=@fix
taskset -c 2,3 python3 lab_load.py sniff   45 c2.csv 10=05_cause2_plan_flip.sql 30=07_cause2_stop_the_bleeding.sql
taskset -c 2,3 python3 lab_load.py adhoc   36 c3.csv 20=09_cause3_fix_forced_parameterization.sql
```

While the load runs, execute `01_diag_cpu_now.sql` in another session. With `sqlcmd`, use `-I` (quoted identifiers on): the scripts that read plan XML need it. After the `adhoc` case, go back with `ALTER DATABASE Sales SET PARAMETERIZATION SIMPLE;`.

## Scripts

| # | Script | What it does |
|---|--------|--------------|
| 01 | `01_diag_cpu_now.sql` | **Start here:** 10-second window. Is it SQL Server, do queries explain it, and which ones |
| 02 | `02_top_by_average.sql` | The usual "top by average" script, to compare. It points at the wrong query |
| 03 | `03_cause1_convert_plan.sql` | Cause 1: the two plans, and cached plans where a conversion cancels a seek |
| 04 | `04_cause1_fix.md` | Fix for cause 1 in .NET, JDBC, Python and T-SQL |
| 05 | `05_cause2_plan_flip.sql` | Cause 2 (LAB ONLY): the biggest customer compiles the plan for everyone |
| 06 | `06_cause2_diag.sql` | Which parameter value the cached plan was compiled for |
| 07 | `07_cause2_stop_the_bleeding.sql` | Emergency: remove one plan from the cache |
| 08a/b/c | `08a_..covering_index`, `08b_..recompile`, `08c_..psp_compat160` | Three permanent fixes for cause 2, with their cost |
| 09 | `09_cause3_fix_forced_parameterization.sql`, `09b_cause3_diag_single_use.sql` | Cause 3: single-use plans, and the fix when you can't change the code |
| 10 | `10_alert_high_cpu.sql` | Prevention: alert on sustained CPU |
| 11 | `11_query_store_regressed.sql` | Prevention: what costs more per execution than before (Query Store, 2016+) |
| 12 | `12_xe_implicit_conversions.sql` | Prevention: record conversions that cancel a seek |
| - | `lab_load.py` | Workload and per-second sampler used for the charts |

## Lab results

`sample-output/` has the real output (SQL Server 2022 CU28) and the per-second timelines (`*.csv`).

| Case | Before | After |
|------|--------|-------|
| 1. `nvarchar` parameter on a `varchar` column | 97% CPU, 65 requests/s, median 368 ms, 1,071 pages per lookup | 7% CPU, 120 requests/s, median 1 ms, 3 pages |
| 2. Plan compiled for the biggest customer | 95% CPU, 22 requests/s | 6% CPU, 200 requests/s after removing the plan |
| 2. Permanent fixes at 200 calls/s | 95% CPU (bad plan) | covering index 9%, `RECOMPILE` 19%, compatibility level 160 7% |
| 3. Literals in the query text | 99% CPU, finished queries explain 4% of it | 13% CPU with forced parameterization |

## Key points

- Sort by total CPU in a short window. By average, the report ranked first with 5% of the CPU; the query using 95% took 29 ms.
- `sys.dm_exec_query_stats` counts execution, not compilation, and only finished executions. If it doesn't explain the CPU, look at compiles and at running requests.
- With `SQL_*` collations, an `nvarchar` parameter on a `varchar` column causes a scan. With Windows collations it usually stays a more expensive seek.
- `SQL Compilations/sec` stayed at about 380 after the fix for cause 3, because it also counts the cheap auto-parameterization step. Use CPU as the proof.
- Forced parameterization and the compatibility level affect the whole database. Test them first.
- `DBCC FREEPROCCACHE` without arguments removes every plan. Pass the `plan_handle`.
- `cpu_count` is what the operating system shows to SQL Server. If affinity or edition limits leave some CPUs unused, adjust the percentage.
- `ONLINE = ON` for index builds requires Enterprise edition.
