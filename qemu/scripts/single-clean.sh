#!/bin/bash
# Keep only the clean-clone instance: kill everything, then start the clean tree once.
set -uo pipefail
pkill -f 'camera_ui.py' 2>/dev/null
pkill -f 'bodydata-launch.py' 2>/dev/null
pkill -f 'qemu-system-aarch64' 2>/dev/null
sleep 4
echo "remaining camera_ui windows: $(xdotool search --classname 'camera_ui' 2>/dev/null | wc -l)"

cd "$HOME/a7c2-clean" || exit 1
export DISPLAY=:0
setsid nohup env DISPLAY=:0 GDK_BACKEND=x11 NO_AT_BRIDGE=1 \
  ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/clean-gui.log" 2>&1 < /dev/null &

WID=""
for i in $(seq 1 45); do
  sleep 4
  WID=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
  [ -n "$WID" ] && break
done
echo "window: ${WID:-none} after $((i*4))s"
sleep 55
xwd -id "$WID" -silent | convert xwd:- /mnt/c/Users/Administrator/Desktop/shots/49-single.png
echo "captured 49-single.png"
echo "windows now: $(xdotool search --classname 'camera_ui' 2>/dev/null | wc -l)"
