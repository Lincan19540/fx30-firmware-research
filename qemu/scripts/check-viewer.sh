#!/bin/bash
echo "--- GUI / viewer processes ---"
ps -eo pid,etime,args --no-headers | grep -Ei 'ramfb|gtk|viewer|start-menu|camera_ui' | grep -v grep | head -6
echo
echo "--- run log for display errors ---"
grep -iE 'display|cannot open|gtk|wayland|DISPLAY' "$HOME/run-interactive.log" | head -10
echo
echo "--- menu window log (if any) ---"
RUN=$(ls -dt "$HOME"/a7c2-qemu/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
grep -iE 'window|gtk|viewer|display' "$RUN/console.log" 2>/dev/null | tail -8
echo
echo "--- DISPLAY in this shell ---"
echo "DISPLAY=$DISPLAY WAYLAND_DISPLAY=$WAYLAND_DISPLAY"
