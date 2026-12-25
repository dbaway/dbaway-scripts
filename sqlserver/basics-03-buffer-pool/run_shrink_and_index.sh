#!/bin/bash
# LAB ONLY. Takes memory away from 8 GB to 512 MB, then fixes it with a narrow index. The first run after each change ("settle") is not counted.
cd "$(dirname "$0")" && . ./lib.sh; header
mem 8192; q -d Sales -Q "drop index if exists IX_Orders_Total on Orders" >/dev/null
q -d Sales -h -1 -Q "set nocount on; select 'full scan rows',count(*) from Orders where Notes<>'z'"
for m in 8192 4096 2048 1536 1024 768 512; do mem $m; M settle; M run; M run; M run; done
echo "== index at 512 MB"; q -i /dev/stdin < 02_index.sql | tail -2; M settle; M run; M run; M run
mem 8192
