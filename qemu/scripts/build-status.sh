#!/bin/bash
echo "=== build.log ==="
if [ -f "$HOME/build.log" ]; then
  echo "size: $(stat -c %s "$HOME/build.log") bytes"
  tail -20 "$HOME/build.log"
else
  echo "no build.log yet"
fi
echo
echo "=== running build processes ==="
ps -eo pid,etime,comm,args --no-headers | grep -E 'ninja|cc1|meson|configure|build-qemu' | grep -v grep | head -10
echo
echo "=== qemu build dir ==="
ls -d "$HOME"/a7c2-qemu/build* 2>/dev/null || echo "(no build dir yet)"
