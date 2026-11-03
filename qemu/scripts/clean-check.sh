#!/bin/bash
export DISPLAY=:0
echo "=== windows ==="
xdotool search --classname 'camera_ui' 2>/dev/null | tail -3
echo "=== processes ==="
ps -eo pid,etime,comm --no-headers | awk '$3 ~ /qemu-system|camera_ui/' | head -4
echo "=== clean-gui.log tail ==="
tail -20 "$HOME/clean-gui.log" 2>/dev/null
echo "=== newest run in clean tree ==="
RUN=$(ls -dt "$HOME"/a7c2-clean/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
echo "$RUN"
[ -n "$RUN" ] && tail -6 "$RUN/console.log" 2>/dev/null
echo "=== capture if window exists ==="
WID=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
if [ -n "$WID" ]; then
  xwd -id "$WID" -silent | convert xwd:- /mnt/c/Users/Administrator/Desktop/shots/48-clean.png && echo "captured 48-clean.png"
else
  echo "no window"
fi
