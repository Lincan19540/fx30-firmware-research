#!/bin/bash
# Hard reset: kill everything, verify no windows, start once, report state.
set -uo pipefail
C="$HOME/a7c2-clean"
cd "$C" || exit 1
pkill -9 -f 'camera_ui.py' 2>/dev/null
pkill -9 -f 'bodydata-launch.py' 2>/dev/null
pkill -9 -f 'qemu-system-aarch64' 2>/dev/null
pkill -9 -f 'qemu-menu-probe.py' 2>/dev/null
sleep 6
export DISPLAY=:0
echo "windows after kill: $(xdotool search --classname 'camera_ui' 2>/dev/null | wc -l)"

rm -rf runtime/analysis/camera-instances runtime/analysis/menu-runs
echo "state cleared"

setsid nohup env DISPLAY=:0 GDK_BACKEND=x11 NO_AT_BRIDGE=1 \
  ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/prompt-test.log" 2>&1 < /dev/null &

for i in $(seq 1 50); do
  sleep 3
  W=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
  [ -n "$W" ] && break
done
echo "window: ${W:-none} after $((i*3))s; windows=$(xdotool search --classname 'camera_ui' 2>/dev/null | wc -l)"
sleep 35
xwd -id "$W" -silent | convert xwd:- /mnt/c/Users/Administrator/Desktop/shots/61-reset.png
echo "captured 61-reset.png"
echo "--- log tail ---"
tail -6 "$HOME/prompt-test.log"
echo "--- qemu ---"
ps -eo pid,etime,comm --no-headers | awk '$3 ~ /qemu-system/'
