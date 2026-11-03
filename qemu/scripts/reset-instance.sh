#!/bin/bash
pkill -f 'camera_ui.py' 2>/dev/null
pkill -f 'bodydata-launch.py' 2>/dev/null
pkill -f 'qemu-system-aarch64' 2>/dev/null
sleep 3
DIR="$HOME/a7c2-qemu/runtime/analysis/camera-instances/default"
if [ -d "$DIR" ]; then
  rm -rf "$DIR"
  echo "removed $DIR"
else
  echo "no instance dir"
fi
ls -la "$HOME/a7c2-qemu/runtime/analysis/camera-instances/" 2>/dev/null
echo "--- remaining qemu processes ---"
ps -eo pid,comm --no-headers | grep qemu-system | grep -v grep || echo none
