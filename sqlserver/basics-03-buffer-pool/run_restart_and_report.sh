#!/bin/bash
# LAB ONLY: restarts the server three times. Cold memory against warm memory, then a full-table report at 2 GB.
cd "$(dirname "$0")" && . ./lib.sh; header
q -d Sales -Q "drop index if exists IX_Orders_Total on Orders" >/dev/null
echo "== restart: empty memory"; mem 8192
for k in 1 2 3; do restart; M "after restart"; M again; done
echo "== a report at 2 GB"; mem 2048
for k in 1 2 3; do M settle; M before; report; M "after report"; M again; done
mem 8192
