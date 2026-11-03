#!/bin/bash
echo "=== gui.log tail ==="
tail -30 "$HOME/gui.log" 2>/dev/null
echo
echo "=== processes ==="
ps -eo pid,etime,comm --no-headers | grep -E 'camera_ui|qemu-system|python3' | head -6
echo
echo "=== newest run ==="
RUN=$(ls -dt "$HOME"/a7c2-qemu/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
echo "$RUN"
[ -f "$RUN/console.log" ] && tail -8 "$RUN/console.log"
echo
echo "=== locks ==="
ls -la "$HOME"/a7c2-qemu/runtime/analysis/camera-instances/ 2>/dev/null
