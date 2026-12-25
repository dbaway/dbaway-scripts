# SQL Server buffer pool: how much memory do you really need?

Scripts and lab for DBA Way **SQL Server Basics, episode 3**. A healthy server loses its memory, half at a time, until it breaks. Then a narrow index fixes it without giving any memory back. Every script states its minimum SQL Server version.

> **Lab only:** `00_setup.sql` drops and recreates a `Sales` database, and the `run_*.sh` scripts lower `max server memory`, restart the server and drop an index. Never run them against production. `03_memory_by_database.sql` and `04_memory_by_index.sql` are read only.

## Lab

Needs about 8 GB of free disk and a Docker host with more than 8 GB of memory. The scripts expect a container named `c3lab`.

```bash
export LAB_SA_PASSWORD='<strong password>'
docker run -d --name c3lab -v c3data:/var/opt/mssql -e ACCEPT_EULA=Y -e MSSQL_PID=Developer \
  -e MSSQL_SA_PASSWORD="$LAB_SA_PASSWORD" mcr.microsoft.com/mssql/server:2022-latest
. ./lib.sh
q -i /dev/stdin < 00_setup.sql
q -i /dev/stdin < 01_workload.sql
bash run_shrink_and_index.sh
bash run_restart_and_report.sh
bash run_memory_contents_and_ple.sh
```

## What we measured

8,000,000 orders (3 GB). The workload opens 50,000 screens. Each one adds up 50 orders, taken from the newest quarter of the table (about 750 MB). Medians of three runs.

| max server memory | Table in memory | Time | Disk reads |
|-------------------|-----------------|------|------------|
| 8 GB | 1,822 MB | 1.9 s | 0 |
| 4 GB | 1,822 MB | 2.0 s | 0 |
| 2 GB | 1,658 MB | 1.8 s | 0 |
| 1.5 GB | 1,099 MB | 2.0 s | 0 |
| 1 GB | 645 MB | 6.9 s | 14,993 |
| 768 MB | 391 MB | 16.1 s | 37,473 |
| 512 MB | 136 MB | 75.9 s | 48,191 |
| 512 MB with the narrow index | 128 MB | 2.2 s | 0 |

The lab disk is fast (about 0.3 ms per read). A slower disk makes the fall worse.

## Scripts

| Script | What it does |
|--------|--------------|
| `00_setup.sql` | Creates the database (SQL Server 2022+) |
| `01_workload.sql` | The screen, the workload and the `Measure` procedure |
| `02_index.sql` | The narrow index: 147 MB instead of 3 GB |
| `03_memory_by_database.sql` | Memory used by each database |
| `04_memory_by_index.sql` | Memory used by each index in the current database |
| `run_shrink_and_index.sh` | The table above |
| `run_restart_and_report.sh` | Empty memory after a restart; a full-table report at 2 GB |
| `run_memory_contents_and_ple.sh` | What fills the memory; page life expectancy before and after a report |

## Key points

- What matters is the working set, the part of the data you keep coming back to, not the size of the table.
- `max server memory` is not only for data pages. At 1 GB our table got about 645 MB.
- Performance does not fall little by little. It is flat until the working set no longer fits.
- Page life expectancy fell from 336 to 1 after one report at 2 GB, and the screen stayed at 2 seconds. Check if disk reads went up and stayed up. At 1.5 GB, one of three reports did slow the screen (1.7 to 3.4 s).
- An index is not free: it uses disk, and every new row is written there too. Building it blocks writes unless you use `ONLINE = ON`, which needs Enterprise edition.

Real output of every run is in [`sample-output/`](sample-output).
