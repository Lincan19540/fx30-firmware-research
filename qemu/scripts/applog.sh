#!/bin/bash
RUN=$(ls -dt "$HOME"/a7c2-qemu/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
LOG="$RUN/console.log"
echo "run: $RUN"
echo "=== APPLOG lines with level E/W ==="
grep -nE 'OBS APPLOG .* [EW] ' "$LOG" 2>/dev/null | head -12
echo
echo "=== context around first APPLOG E ==="
N=$(grep -nE 'OBS APPLOG .* E ' "$LOG" 2>/dev/null | head -1 | cut -d: -f1)
if [ -n "$N" ]; then
  sed -n "$((N-12)),$((N+6))p" "$LOG" | cut -c1-160
fi
echo
echo "=== any ERROR/FAIL in guest before that ==="
grep -nE 'ERROR|FAIL|error:' "$LOG" 2>/dev/null | head -10
