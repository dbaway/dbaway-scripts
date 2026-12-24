#!/bin/bash
# LAB ONLY. The same one-row UPDATE, with SQL Server killed (no clean shutdown) at six different moments.
# Reads the .mdf directly to see what is on disk. Needs LAB_SA_PASSWORD and a container named c2lab with 00_setup.sql applied.
P="${LAB_SA_PASSWORD:?set LAB_SA_PASSWORD}"; C=c2lab; D=/var/opt/mssql/data
q(){ docker exec -i $C /opt/mssql-tools18/bin/sqlcmd -C -I -S localhost -U sa -P "$P" -h -1 -W "$@"; }
w(){ for i in $(seq 60); do q -d ${1:-Sales} -Q "select 1" >/dev/null 2>&1 && return; sleep .5; done; }
disk(){ docker exec $C sh -c "echo \"   data file on disk: STOCK-10 x\$(grep -a -o STOCK-10 $D/Sales.mdf|wc -l), STOCK-09 x\$(grep -a -o STOCK-09 $D/Sales.mdf|wc -l)\""; }
row(){ echo "   SELECT after restart: $(q -d Sales -Q 'set nocount on; select Qty from dbo.Stock where ProductID=7')"; }
kill9(){ T0=$(date -u +%Y-%m-%dT%H:%M:%SZ); docker kill -s KILL $C >/dev/null; }
up(){ docker start $C >/dev/null; w; sleep 1; docker logs --since $T0 $C 2>&1 | grep -E "rolled (forward|back) in database 'Sales'" | sed 's/^[^ ]* [^ ]* [^ ]* */   log: /' | cut -c1-90; }
reset(){ q -d Sales -Q "set nocount on; update dbo.Stock set Qty='STOCK-10'; checkpoint;"; }
echo "== 1. Changed in memory, not committed"; reset
q -d Sales -Q "set nocount on; begin tran; update dbo.Stock set Qty='STOCK-09' where ProductID=7; waitfor delay '00:01:00'" >/dev/null 2>&1 & sleep 2; disk; kill9; up; row
echo "== 2. Not committed, but a checkpoint wrote the page"; reset
q -d Sales -Q "set nocount on; begin tran; update dbo.Stock set Qty='STOCK-09' where ProductID=7; checkpoint; waitfor delay '00:01:00'" >/dev/null 2>&1 & sleep 2; disk; kill9; up; row
python3 crash_client.py   # cases 3, 4 and 5: the client runs outside the container, so it survives the crash
echo "== 6. Committed, then the log file is lost (needs /var/opt/mssql on the volume c2data)"; reset
q -d Sales -Q "set nocount on; update dbo.Stock set Qty='STOCK-09' where ProductID=7;"; kill9
docker run --rm -u 0 -v c2data:/var/opt/mssql --entrypoint mv mcr.microsoft.com/mssql/server:2022-latest $D/Sales_log.ldf $D/Sales_log.lost
docker start $C >/dev/null; w master; sleep 3; disk
q -Q "set nocount on; select '   state: '+state_desc from sys.databases where name='Sales'"; q -Q "use Sales" 2>&1 | head -3 | cut -c1-170 | sed 's/^/   /'
docker stop $C >/dev/null; docker run --rm -u 0 -v c2data:/var/opt/mssql --entrypoint sh mcr.microsoft.com/mssql/server:2022-latest -c "rm -f $D/Sales_log.ldf; mv $D/Sales_log.lost $D/Sales_log.ldf"; docker start $C >/dev/null; w; echo "   log file back:"; row
