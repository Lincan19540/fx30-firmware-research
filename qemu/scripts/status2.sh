#!/bin/bash
echo "=== uptime ==="
uptime
echo "=== memory ==="
free -h | head -2
echo "=== processes ==="
ps -eo pid,etime,rss,comm --no-headers | awk '$4 ~ /qemu-system|camera_ui/ {printf "%s %s rss=%dMB %s\n", $1, $2, $3/1024, $4}'
echo "=== window ==="
export DISPLAY=:0
xdotool search --classname 'camera_ui' 2>/dev/null | tail -1 || echo none
echo "=== run dir ==="
ls -dt "$HOME"/a7c2-qemu/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1
