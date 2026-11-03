#!/bin/bash
# Test: guest memory 20480 -> 24576, restart the GUI, capture the first screen.
set -uo pipefail
cd "$HOME/a7c2-qemu" || exit 1
sed -i 's/^  memory_config=[0-9]*$/  memory_config=24576/' runtime/analysis/qemu-kernel-probe.sh
echo "=== memory_config now ==="
grep -n 'memory_config=' runtime/analysis/qemu-kernel-probe.sh

pkill -f 'camera_ui.py' 2>/dev/null
pkill -f 'bodydata-launch.py' 2>/dev/null
pkill -f 'qemu-system-aarch64' 2>/dev/null
sleep 3

export DISPLAY=:0
setsid nohup env DISPLAY=:0 GDK_BACKEND=x11 NO_AT_BRIDGE=1 \
  ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/gui.log" 2>&1 < /dev/null &

for i in $(seq 1 40); do
  sleep 4
  WID=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
  [ -n "$WID" ] && break
done
if [ -z "${WID:-}" ]; then echo "no window"; tail -8 "$HOME/gui.log"; exit 1; fi
echo "window $WID after $((i*4))s; waiting for boot"
sleep 50
xwd -id "$WID" -silent | convert xwd:- /mnt/c/Users/Administrator/Desktop/shots/46-mem24576.png
echo "captured 46-mem24576.png"
echo "=== qemu ==="
ps -eo pid,etime,rss,comm --no-headers | awk '$4 ~ /qemu-system/ {printf "pid=%s elapsed=%s rss=%dMB\n", $1, $2, $3/1024}'
free -h | head -2
