#!/bin/bash
# Bisect step B: with menu-runs already gone, also remove camera-instances, restart, capture.
set -uo pipefail
C="$HOME/a7c2-clean"
cd "$C" || exit 1
pkill -f 'camera_ui.py' 2>/dev/null
pkill -f 'qemu-system-aarch64' 2>/dev/null
sleep 4
echo "before: camera-instances files = $(find runtime/analysis/camera-instances -type f 2>/dev/null | wc -l)"
rm -rf runtime/analysis/camera-instances
echo "removed camera-instances"

export DISPLAY=:0
setsid nohup env DISPLAY=:0 GDK_BACKEND=x11 NO_AT_BRIDGE=1 \
  ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/testB.log" 2>&1 < /dev/null &

for i in $(seq 1 45); do
  sleep 4
  W=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
  [ -n "$W" ] && break
done
echo "window: ${W:-none} after $((i*4))s"
sleep 55
xwd -id "$W" -silent | convert xwd:- /mnt/c/Users/Administrator/Desktop/shots/55-testB.png
echo "captured 55-testB.png"
echo "camera-instances recreated: $(find runtime/analysis/camera-instances -type f 2>/dev/null | wc -l) files"
