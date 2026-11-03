#!/bin/bash
# Fresh restart for manual operation: clear faulted instance state, launch GUI with X11 backend.
set -uo pipefail
pkill -f 'camera_ui.py' 2>/dev/null
pkill -f 'bodydata-launch.py' 2>/dev/null
pkill -f 'qemu-system-aarch64' 2>/dev/null
sleep 3

DIR="$HOME/a7c2-qemu/runtime/analysis/camera-instances/default"
[ -d "$DIR" ] && rm -rf "$DIR" && echo "cleared instance state"

cd "$HOME/a7c2-qemu" || exit 1
export DISPLAY=:0
export GDK_BACKEND=x11
setsid nohup env DISPLAY=:0 GDK_BACKEND=x11 NO_AT_BRIDGE=1 \
  ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/gui.log" 2>&1 < /dev/null &

echo "launched, waiting for window..."
for i in $(seq 1 40); do
  sleep 4
  WID=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
  if [ -n "$WID" ]; then
    echo "window ready: $WID after $((i*4))s"
    sleep 8
    xwd -id "$WID" -silent | convert xwd:- /mnt/c/Users/Administrator/Desktop/shots/40-ready.png
    echo "captured 40-ready.png"
    exit 0
  fi
done
echo "no window after 160s; gui.log tail:"
tail -12 "$HOME/gui.log"
