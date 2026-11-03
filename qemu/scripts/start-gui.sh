#!/bin/bash
cd "$HOME/a7c2-qemu" || exit 1
pkill -f 'camera_ui.py' 2>/dev/null; pkill -f 'qemu-system-aarch64' 2>/dev/null; sleep 3
setsid nohup ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/gui.log" 2>&1 < /dev/null &
echo "launched, waiting for window..."
for i in $(seq 1 40); do
  sleep 4
  W=$(xwininfo -root -tree 2>/dev/null | grep -iE 'sony|a7c2|A7C' | head -3)
  if [ -n "$W" ]; then
    echo "window found after $((i*4))s:"
    echo "$W"
    break
  fi
  if [ $((i % 5)) -eq 0 ]; then echo "  ${i}x4s: still waiting"; fi
done
echo
echo "=== all root children ==="
xwininfo -root -tree 2>/dev/null | head -20
echo
echo "=== start log tail ==="
tail -5 "$HOME/gui.log"
