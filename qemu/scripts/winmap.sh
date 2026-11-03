#!/bin/bash
export DISPLAY=:0
echo "=== camera_ui windows and their pids ==="
for w in $(xdotool search --classname 'camera_ui' 2>/dev/null); do
  pid=$(xprop -id "$w" _NET_WM_PID 2>/dev/null | awk '{print $3}')
  name=$(xprop -id "$w" WM_NAME 2>/dev/null | cut -d'"' -f2)
  alive="no"
  [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null && alive="yes"
  echo "win=$w pid=$pid alive=$alive name=$name"
done
echo
echo "=== camera_ui / qemu processes ==="
ps -eo pid,etime,args --no-headers | grep -E 'camera_ui.py|qemu-system-aarch64 -machine' | grep -v grep | cut -c1-120
