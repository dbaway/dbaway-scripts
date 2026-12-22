# DBA Way #03 - LAB ONLY. Usage: SA_PASSWORD=... python3 lab_sampler.py <out.csv> <seconds>
# Every second: inserts a heartbeat row and reads the queues on the primary (sql1), and reads the age of the
# newest heartbeat on the secondary (sql2). Needs the two containers from the README on the same host (same clock).
import os,subprocess,sys,time,threading
out,dur=sys.argv[1],int(sys.argv[2]);pw=os.environ['SA_PASSWORD']
def run(node,sql,sink):
    p=subprocess.Popen(["docker","exec","-i",node,"/opt/mssql-tools18/bin/sqlcmd","-C","-S","localhost","-U","sa","-P",pw,"-W","-h-1","-s","|","-d","master"],stdin=subprocess.PIPE,stdout=subprocess.PIPE,text=True)
    p.stdin.write(sql);p.stdin.close()
    for l in p.stdout:
        l=l.strip()
        if l.count("|")>=1: sink.append(l.split("|"))
loop="""SET NOCOUNT ON; DECLARE @e datetime2=DATEADD(SECOND,%d,SYSUTCDATETIME());
WHILE SYSUTCDATETIME()<@e BEGIN %s WAITFOR DELAY '00:00:01'; END
GO
"""
A,B=[],[]
hb="INSERT Sales.dbo.Heartbeat DEFAULT VALUES;"
q1="SELECT DATEDIFF(SECOND,'1970-01-01',SYSUTCDATETIME()),rs.log_send_queue_size,rs.redo_queue_size,rs.secondary_lag_seconds,DATEDIFF(SECOND,rs.last_commit_time,p.last_commit_time),rs.is_suspended,rs.log_send_rate,rs.redo_rate FROM sys.dm_hadr_database_replica_states rs JOIN sys.dm_hadr_database_replica_states p ON p.group_database_id=rs.group_database_id AND p.is_primary_replica=1 WHERE rs.is_local=0;"
q2="SELECT DATEDIFF(SECOND,'1970-01-01',SYSUTCDATETIME()),(SELECT DATEDIFF(MILLISECOND,MAX(WrittenAt),SYSUTCDATETIME()) FROM Sales.dbo.Heartbeat);"
ts=[threading.Thread(target=run,args=x) for x in (("sql1",loop%(dur,hb+q1),A),("sql2",loop%(dur,q2),B))]
[t.start() for t in ts];[t.join() for t in ts]
b={int(r[0]):r[1] for r in B}; t0=int(A[0][0])
with open(out,"w") as f:
    f.write("t_s,send_queue_kb,redo_queue_kb,secondary_lag_seconds,commit_gap_s,is_suspended,log_send_rate_kb_s,redo_rate_kb_s,real_staleness_ms\n")
    for r in A: f.write(",".join([str(int(r[0])-t0)]+r[1:]+[b.get(int(r[0]),"")])+"\n")
