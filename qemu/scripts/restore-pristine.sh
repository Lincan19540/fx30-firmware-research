#!/bin/bash
# Restore the pristine pinned binary into the clean tree, then restart and capture.
set -uo pipefail
C="$HOME/a7c2-clean"
OLD="$HOME/a7c2-qemu/runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64"
DST="$C/runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64"
pkill -f 'camera_ui.py' 2>/dev/null
pkill -f 'qemu-system-aarch64' 2>/dev/null
sleep 4
cp "$OLD" "$DST"
echo "restored binary: $(sha256sum "$DST" | cut -d' ' -f1 | cut -c1-16)  $(stat -c %s "$DST")"
echo "state: camera-instances=$(find "$C/runtime/analysis/camera-instances" -type f 2>/dev/null | wc -l) files, menu-runs=$(find "$C/runtime/analysis/menu-runs" -type f 2>/dev/null | wc -l) files"

cd "$C" || exit 1
export DISPLAY=:0
setsid nohup env DISPLAY=:0 GDK_BACKEND=x11 NO_AT_BRIDGE=1 \
  ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/pristine.log" 2>&1 < /dev/null &
for i in $(seq 1 45); do
  sleep 4
  W=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
  [ -n "$W" ] && break
done
echo "window: ${W:-none} after $((i*4))s"
sleep 55
xwd -id "$W" -silent | convert xwd:- /mnt/c/Users/Administrator/Desktop/shots/56-pristine.png
echo "captured 56-pristine.png"
