# LAB ONLY. Cases 3, 4 and 5. The client runs outside the container; the server is killed with SIGKILL (process death, not a real power cut).
# pip install pymssql. Needs LAB_SA_PASSWORD, container c2lab with port 14333 published, root on the Docker host.
import os,signal,subprocess as sp,threading,time,pymssql
P=os.environ['LAB_SA_PASSWORD']; C='c2lab'
sh=lambda c: sp.run(c,shell=True,capture_output=True,text=True).stdout.strip()
def con(): return pymssql.connect(server='127.0.0.1',port=14333,user='sa',password=P,database='Sales',autocommit=True,login_timeout=3)
def pids(): return [int(x.split()[0]) for x in sh(f'docker top {C} -eo pid,comm').splitlines()[1:] if 'sqlservr' in x]
def kill(p):
    for x in p:
        try: os.kill(x,signal.SIGKILL)
        except ProcessLookupError: pass
def up():
    sh(f'docker wait {C}'); sh(f'docker start {C}')
    for _ in range(120):
        try: return con()
        except Exception: time.sleep(.5)
    raise SystemExit('server did not start')
def one(c,q):
    k=c.cursor(); k.execute(q); return k.fetchone()[0]
def run(c,q): c.cursor().execute(q)
def reset(c): run(c,"UPDATE dbo.Stock SET Qty='STOCK-10'; CHECKPOINT;")
def disk(): return sh(f"docker exec {C} sh -c 'grep -a -o STOCK-.. /var/opt/mssql/data/Sales.mdf | sort | uniq -c'")
c=up() if not pids() else con()
run(c,"ALTER DATABASE Sales SET DELAYED_DURABILITY=ALLOWED")
print('== 3. Committed, server killed before the client gets the answer'); reset(c); p=pids()
threading.Timer(2,kill,[p]).start()
try: one(c,"SET NOCOUNT ON; BEGIN TRAN; UPDATE dbo.Stock SET Qty='STOCK-09' WHERE ProductID=7; COMMIT; WAITFOR DELAY '00:00:30'; SELECT 'done'"); print('   client: done')
except Exception as e: print('   client got an error:',type(e).__name__,str(e)[:150].replace(chr(10),' '))
c=up(); print('   SELECT after restart:',one(c,'SELECT Qty FROM dbo.Stock WHERE ProductID=7'))
def trial(opt):
    global c
    reset(c); time.sleep(.3); p=pids()
    r=one(c,f"SET NOCOUNT ON; BEGIN TRAN; UPDATE dbo.Stock SET Qty='STOCK-09' WHERE ProductID=7; COMMIT TRAN WITH (DELAYED_DURABILITY={opt}); SELECT 'done'")
    kill(p); c=up(); print(f"   client: {r} | after restart: {one(c,'SELECT Qty FROM dbo.Stock WHERE ProductID=7')}",flush=True)
for n,opt in (('4. Normal COMMIT','OFF'),('5. Delayed durability','ON')):
    print(f'== {n}: killed right after the client is told it is done (5 runs)')
    for _ in range(5): trial(opt)
print('== 5b. Insert loop, one commit per row: last id confirmed to the client vs last id after restart (3 runs each)')
for opt in ('OFF','ON'):
    for _ in range(3):
        run(c,'TRUNCATE TABLE dbo.Ins; CHECKPOINT;'); p=pids(); threading.Timer(2,kill,[p]).start(); a=i=0
        try:
            while True:
                i+=1; one(c,f"SET NOCOUNT ON; BEGIN TRAN; INSERT dbo.Ins VALUES({i},'x'); COMMIT TRAN WITH (DELAYED_DURABILITY={opt}); SELECT 1"); a=i
        except Exception: pass
        c=up(); f=one(c,'SELECT ISNULL(MAX(id),0) FROM dbo.Ins'); print(f'   DELAYED_DURABILITY={opt}: confirmed {a}, found {f}, confirmed but lost {max(a-f,0)}',flush=True)
