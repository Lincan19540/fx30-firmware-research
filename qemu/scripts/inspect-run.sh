#!/bin/bash
cd "$HOME/a7c2-qemu" || exit 1
echo "=== menu-runs dirs (newest 3) ==="
ls -dt runtime/analysis/menu-runs/*/ 2>/dev/null | head -3
RUN=$(ls -dt runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
if [ -n "$RUN" ]; then
  echo "newest run: $RUN"
  echo
  echo "=== files in run ==="
  find "$RUN" -maxdepth 2 -type f 2>/dev/null | head -20
  echo
  for f in "$RUN"*.log "$RUN"logs/*.log; do
    [ -f "$f" ] || continue
    echo "===== $f (head 30) ====="
    head -30 "$f"
    echo "----- tail 10 -----"
    tail -10 "$f"
  done
fi
echo
echo "=== any qemu/app process still alive? ==="
ps -eo pid,etime,comm --no-headers | grep -Ei 'qemu|python3' | grep -v grep | head
