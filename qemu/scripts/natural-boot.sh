#!/bin/bash
pkill -f 'camera_ui.py' 2>/dev/null
pkill -f 'qemu-system-aarch64' 2>/dev/null
sleep 3
cd "$HOME/a7c2-qemu/runtime/analysis" || exit 1
setsid nohup python3 menu_control.py --no-open --natural-boot --port 8792 \
  > "$HOME/natural.log" 2>&1 < /dev/null &
echo "started natural-boot console, waiting 75s"
sleep 75
echo "=== console log ==="
tail -6 "$HOME/natural.log"
echo "=== instance dir ==="
ls -la "$HOME/a7c2-qemu/runtime/analysis/camera-instances/default/" 2>/dev/null
echo "=== processes ==="
ps -eo pid,etime,comm --no-headers | awk '$3 ~ /qemu-system|python3/' | head -4
