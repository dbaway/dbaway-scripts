#!/bin/bash
# LAB ONLY: restarts the server. What fills the memory, and what a big report does to page life expectancy. Takes about 8 minutes.
cd "$(dirname "$0")" && . ./lib.sh; header
q -d Sales -Q "drop index if exists IX_Orders_Total on Orders" >/dev/null
mem 8192; restart
echo "== 8 GB, after reading the whole table"; report; q -d Sales -i /dev/stdin < 03_memory_by_database.sql; q -d Sales -i /dev/stdin < 04_memory_by_index.sql; M 'all in memory'
echo "== 1.5 GB: only just fits. A report runs next to it"; mem 1536
for k in 1 2 3; do M settle; M before; report; M "after report"; M again; done
echo "== 2 GB: quiet for 5 minutes, then the report"; mem 2048; M settle; M settle; sleep 320; M before; report; M "after report"; M again
echo "== narrow index at 8 GB, for reference"; mem 8192; q -d Sales -i /dev/stdin < 02_index.sql | tail -2; M settle; M run; M run; q -d Sales -i /dev/stdin < 04_memory_by_index.sql
