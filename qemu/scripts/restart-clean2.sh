#!/bin/bash
# Restart the clean-clone instance for manual operation.
set -uo pipefail
pkill -f 'camera_ui.py' 2>/dev/null
pkill -f 'bodydata-launch.py' 2>/dev/null
pkill -f 'qemu-system-aarch64' 2>/dev/null
sleep 5
echo "windows left: $(xdotool search --classname 'camera_ui' 2>/dev/null | wc -l)"

cd "$HOME/a7c2-clean" || exit 1
export DISPLAY=:0
setsid nohup env DISPLAY=:0 GDK_BACKEND=x11 NO_AT_BRIDGE=1 \
  ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/clean-gui.log" 2>&1 < /dev/null &

for i in $(seq 1 45); do
  sleep 4
  W=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
  [ -n "$W" ] && break
done
echo "window: ${W:-none} after $((i*4))s"
sleep 45
bash /mnt/c/Users/Administrator/Documents/deepseek-harness/default-workspace/staging/ui.sh shot 52-handover.png
echo "windows now: $(xdotool search --classname 'camera_ui' 2>/dev/null | wc -l)"
