#!/usr/bin/env python3
"""LAB ONLY. Application workload + per-second sampler for the high CPU lab.
Usage: SA_PASSWORD=... python3 lab_load.py <case> <seconds> <out.csv> [t=file.sql|t=@fix ...]
Cases: convert (nvarchar parameter on a varchar column), sniff (stored procedure), adhoc (literals in the text).
'20=fix.sql' runs a script at second 20; '20=@fix' switches the application to its fixed version.
CPU is the CPU time of the sqlservr process (/proc) over the CPUs given to the container (LAB_CPUS, default 2).
"""
import os, random, subprocess, sys, threading, time
import pyodbc
CASE, SECS, OUT = sys.argv[1], int(sys.argv[2]), sys.argv[3]
EVENTS = sorted((float(a.split("=", 1)[0]), a.split("=", 1)[1]) for a in sys.argv[4:])
CPUS = int(os.environ.get("LAB_CPUS", 2)); BOX = os.environ.get("LAB_CONTAINER", "sqlcpu")
RATE = {"convert": 120, "sniff": 200, "adhoc": 400}[CASE]; WORKERS = 24
CS = ("DRIVER={ODBC Driver 18 for SQL Server};SERVER=localhost;DATABASE=Sales;UID=sa;TrustServerCertificate=yes;PWD=" + os.environ["SA_PASSWORD"])
stop, fixed, lock, lat = threading.Event(), threading.Event(), threading.Lock(), []

REPORT = """SELECT TOP (10) c.RegionID, YEAR(o.OrderDate) AS y, COUNT_BIG(*) AS n, SUM(o.Amount) AS amount, COUNT(DISTINCT o.CustomerID) AS customers
FROM dbo.Orders AS o JOIN dbo.Customers AS c ON c.CustomerID = o.CustomerID
GROUP BY c.RegionID, YEAR(o.OrderDate) ORDER BY amount DESC OPTION (MAXDOP 1);"""
ADHOC = """SELECT o.OrderID, o.Amount, c.Name, r.Name, s.TrackingCode, s.Status, ca.Name
FROM dbo.Orders AS o JOIN dbo.Customers AS c ON c.CustomerID = o.CustomerID JOIN dbo.Regions AS r ON r.RegionID = c.RegionID
LEFT JOIN dbo.Shipments AS s ON s.OrderID = o.OrderID LEFT JOIN dbo.Carriers AS ca ON ca.CarrierID = s.CarrierID
WHERE o.OrderID = %d"""

def one(cur):
    if CASE == "convert":
        code = f"TRK{random.randint(1, 200000):010d}"
        if fixed.is_set(): cur.setinputsizes([(pyodbc.SQL_VARCHAR, 20, 0)])      # the fix: declare the real type
        cur.execute("SELECT Status, OrderID FROM dbo.Shipments WHERE TrackingCode = ?", code)
    elif CASE == "sniff":
        cur.execute("{CALL dbo.GetCustomerTotals (?)}", random.randint(2, 200000))
    else:
        cur.execute(ADHOC % random.randint(1, 1000000))
    cur.fetchall()

def worker(i):
    cn = pyodbc.connect(CS, autocommit=True); cur = cn.cursor(); step = WORKERS / RATE; nxt = time.monotonic() + step * i / WORKERS
    while not stop.is_set():
        d = nxt - time.monotonic()
        if d > 0: time.sleep(d)
        else: nxt = time.monotonic()                                             # saturated: no backlog
        a = time.monotonic()
        try: one(cur)
        except pyodbc.Error as e: print("error", str(e)[:120]); cn = pyodbc.connect(CS, autocommit=True); cur = cn.cursor()
        with lock: lat.append((time.monotonic() - a) * 1000)
        nxt += step

def report():
    cn = pyodbc.connect(CS, autocommit=True)
    while not stop.wait(8): cn.execute(REPORT).fetchall()

def pid():
    top = subprocess.check_output(["docker", "top", BOX, "-eo", "pid,comm"], text=True).split("\n")[1:]
    return max((int(l.split()[0]) for l in top if "sqlservr" in l), key=lambda p: ticks(p))
def ticks(p):
    f = open(f"/proc/{p}/stat").read().rsplit(")", 1)[1].split(); return int(f[11]) + int(f[12])

def fire(what):
    if what == "@fix": fixed.set(); return
    cn = pyodbc.connect(CS, autocommit=True)
    for batch in open(what).read().replace("\r", "").split("\nGO"):
        if batch.strip():
            c = cn.execute(batch)
            while c.nextset(): pass

P = pid(); HZ = os.sysconf("SC_CLK_TCK")
th = [threading.Thread(target=worker, args=(i,), daemon=True) for i in range(WORKERS)]
if CASE == "convert": th.append(threading.Thread(target=report, daemon=True))
for t in th: t.start()
time.sleep(4)                                                                    # warm-up, not recorded
lat.clear(); t0 = time.monotonic(); c0 = ticks(P); last = t0
with open(OUT, "w") as f:
    f.write("t_s,cpu_pct,requests_per_s,p50_ms,p95_ms\n")
    for s in range(1, SECS + 1):
        while EVENTS and EVENTS[0][0] <= s - 1: threading.Thread(target=fire, args=(EVENTS.pop(0)[1],)).start()
        time.sleep(max(0, t0 + s - time.monotonic()))
        now, c1 = time.monotonic(), ticks(P)
        with lock: l = sorted(lat); lat.clear()
        q = lambda p: round(l[int(p * (len(l) - 1))], 1) if l else ""
        f.write(f"{s},{100 * (c1 - c0) / HZ / (now - last) / CPUS:.1f},{len(l) / (now - last):.0f},{q(.5)},{q(.95)}\n"); f.flush()
        c0, last = c1, now
stop.set(); time.sleep(.5)
