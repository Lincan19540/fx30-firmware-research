#!/bin/bash
SHOT=/mnt/c/Users/Administrator/Desktop/shots
export DISPLAY=:0
WID=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
echo "window: $WID"
[ -n "$WID" ] && xwd -id "$WID" -silent | convert xwd:- "$SHOT/42-frozen.png" && echo "captured 42-frozen.png"

RUN=$(ls -dt "$HOME"/a7c2-qemu/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
echo "run: $RUN"
echo "=== exception / assert markers ==="
grep -nE 'Exception>|Entering exception monitor|assert|Assertion|BUG|panic' "$RUN/console.log" 2>/dev/null | tail -8
echo "=== console tail 6 ==="
tail -6 "$RUN/console.log" 2>/dev/null
echo "=== processes ==="
ps -eo pid,etime,comm --no-headers | grep -E 'qemu-system|camera_ui' | head -4
