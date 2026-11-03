#!/bin/bash
C="$HOME/a7c2-clean"
echo "=== clean-gui.log (tail 25) ==="
tail -25 "$HOME/clean-gui.log"
echo
RUN=$(ls -dt "$C"/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
echo "=== newest clean run: $RUN ==="
if [ -f "$RUN/console.log" ]; then
  echo "lines: $(wc -l < "$RUN/console.log")"
  tail -15 "$RUN/console.log" | cut -c1-150
  echo "--- panic/exception ---"
  grep -nE 'Kernel panic|Exception>|Entering exception|BUG' "$RUN/console.log" | tail -5
else
  echo "no console.log"
fi
echo
echo "=== qemu / camera processes ==="
ps -eo pid,etime,args --no-headers | grep -E 'qemu-system-aarch64 -machine|camera_ui.py' | grep -v grep | cut -c1-100
