#!/bin/bash
# Test: reset state, start, and stop at the first-run language screen.
set -uo pipefail
C="$HOME/a7c2-clean"
cd "$C" || exit 1
pkill -f 'camera_ui.py' 2>/dev/null
pkill -f 'bodydata-launch.py' 2>/dev/null
pkill -f 'qemu-system-aarch64' 2>/dev/null
sleep 4
rm -rf runtime/analysis/camera-instances runtime/analysis/menu-runs
echo "state cleared"

export DISPLAY=:0
setsid nohup env DISPLAY=:0 GDK_BACKEND=x11 NO_AT_BRIDGE=1 \
  ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/prompt-test.log" 2>&1 < /dev/null &

for i in $(seq 1 45); do
  sleep 3
  W=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
  [ -n "$W" ] && break
done
echo "window: ${W:-none} after $((i*3))s"
sleep 30
xwd -id "$W" -silent | convert xwd:- /mnt/c/Users/Administrator/Desktop/shots/60-start.png
echo "captured 60-start.png"
