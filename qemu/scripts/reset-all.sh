#!/bin/bash
# Full runtime reset (option A): drop instance state and run history, re-prepare, start clean.
set -uo pipefail
cd "$HOME/a7c2-qemu" || exit 1

echo "=== stop everything ==="
pkill -f 'camera_ui.py' 2>/dev/null
pkill -f 'menu_control.py' 2>/dev/null
pkill -f 'bodydata-launch.py' 2>/dev/null
pkill -f 'qemu-system-aarch64' 2>/dev/null
sleep 3

echo "=== remove runtime state ==="
rm -rf runtime/analysis/camera-instances
rm -rf runtime/analysis/menu-runs
rm -f runtime/analysis/.menu-probe.lock
echo "removed: camera-instances, menu-runs, probe lock"

echo "=== re-prepare assets ==="
./start.sh --bodydata incoming/bodydata/BODYDATA.DAT --prepare-only 2>&1 | tail -6

echo "=== start GUI (X11) ==="
export DISPLAY=:0
setsid nohup env DISPLAY=:0 GDK_BACKEND=x11 NO_AT_BRIDGE=1 \
  ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/gui.log" 2>&1 < /dev/null &

for i in $(seq 1 40); do
  sleep 4
  WID=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
  if [ -n "$WID" ]; then
    echo "window: $WID after $((i*4))s"
    sleep 25
    xwd -id "$WID" -silent | convert xwd:- /mnt/c/Users/Administrator/Desktop/shots/44-reset.png
    echo "captured 44-reset.png"
    exit 0
  fi
done
echo "no window; gui.log:"
tail -12 "$HOME/gui.log"
