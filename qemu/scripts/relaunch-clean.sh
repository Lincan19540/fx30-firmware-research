#!/bin/bash
# Clean leftover instances, then start one persistent instance.
cd "$HOME/a7c2-qemu" || exit 1

echo "--- before ---"
ps -eo pid,etime,comm --no-headers | grep -Ei 'qemu-system|python3' | grep -v grep | head -10

pkill -f 'qemu-system-aarch64' 2>/dev/null
pkill -f 'bodydata-launch.py' 2>/dev/null
pkill -f 'menu_control' 2>/dev/null
sleep 4

echo "--- lock holders ---"
for f in runtime/analysis/.menu-probe.lock; do
  [ -e "$f" ] && fuser -v "$f" 2>&1 | head -5
done

echo "--- after cleanup ---"
ps -eo pid,etime,comm --no-headers | grep -Ei 'qemu-system|python3' | grep -v grep | head -10
echo "(none above means clean)"

setsid nohup ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/run-interactive.log" 2>&1 < /dev/null &
sleep 25

echo "--- relaunch: processes ---"
ps -eo pid,etime,comm --no-headers | grep -Ei 'qemu-system|python3' | grep -v grep | head -6
echo "--- relaunch: log tail ---"
tail -12 "$HOME/run-interactive.log"
