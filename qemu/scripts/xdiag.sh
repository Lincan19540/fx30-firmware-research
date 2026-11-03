#!/bin/bash
echo "DISPLAY=$DISPLAY  XAUTHORITY=${XAUTHORITY:-<unset>}"
echo "--- X sockets ---"
ls -l /tmp/.X11-unix/ 2>&1 | head -5
echo "--- xwininfo (stderr visible) ---"
xwininfo -root -tree 2>&1 | head -12
echo "--- xdpyinfo ---"
xdpyinfo 2>&1 | head -5
echo "--- processes ---"
ps -eo pid,etime,comm --no-headers | grep -E 'camera_ui|qemu-system|python3' | head -6
echo "--- gui.log errors ---"
grep -iE 'error|fail|cannot|gtk|display' "$HOME/gui.log" 2>/dev/null | tail -8
