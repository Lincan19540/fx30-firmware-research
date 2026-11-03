#!/bin/bash
cd "$HOME/a7c2-qemu" || exit 1
pkill -f 'camera_ui.py' 2>/dev/null; pkill -f 'qemu-system-aarch64' 2>/dev/null; sleep 4

ls -l /mnt/wslg/.Xauthority 2>&1 | head -2
export DISPLAY=:0
export XAUTHORITY=/mnt/wslg/.Xauthority
export GDK_BACKEND=x11
export NO_AT_BRIDGE=1

setsid nohup env DISPLAY=:0 XAUTHORITY=/mnt/wslg/.Xauthority GDK_BACKEND=x11 NO_AT_BRIDGE=1 \
  ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/gui.log" 2>&1 < /dev/null &

echo "waiting for X window..."
for i in $(seq 1 30); do
  sleep 4
  T=$(xwininfo -root -tree 2>/dev/null)
  if echo "$T" | grep -qiE 'sony|a7c2|A7C'; then
    echo "found after $((i*4))s"
    echo "$T" | grep -iE 'sony|a7c2|A7C'
    exit 0
  fi
  [ $((i % 5)) -eq 0 ] && echo "  ${i}x4s"
done
echo "no matching window; tree:"
xwininfo -root -tree 2>&1 | head -15
