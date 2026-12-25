# Helpers for the lab scripts. Needs LAB_SA_PASSWORD and a container named c3lab with 00_setup.sql and 01_workload.sql applied.
: "${LAB_SA_PASSWORD:?set LAB_SA_PASSWORD}"
q(){ docker exec -i c3lab /opt/mssql-tools18/bin/sqlcmd -C -I -S localhost -U sa -P "$LAB_SA_PASSWORD" -W -s '|' "$@"; }
# Changes max server memory. Lowering it empties part of the cache: LAB ONLY
mem(){ q -Q "exec sp_configure 'show advanced options',1; reconfigure; exec sp_configure 'max server memory (MB)',$1; reconfigure" >/dev/null; sleep 3; }
# 50,000 screens, one line of results
M(){ q -d Sales -h -1 -Q "set nocount on; exec Measure '$1'"; }
# A report that reads the whole table
report(){ q -d Sales -h -1 -Q "set nocount on; declare @t datetime2=sysdatetime(),@c int; select @c=count(*) from Orders where Notes<>'z' option(maxdop 1); select 'report ms',datediff(ms,@t,sysdatetime())"; }
restart(){ docker restart c3lab >/dev/null; for i in $(seq 60); do q -d Sales -Q "select 1" >/dev/null 2>&1 && break; sleep .5; done; sleep 3; }
header(){ echo "step|max_mem_MB|ms|logical_reads|disk_reads|disk_MB|avg_read_ms|sales_in_memory_MB|ple"; }
