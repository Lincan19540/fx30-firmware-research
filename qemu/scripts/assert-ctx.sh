#!/bin/bash
C="$HOME/a7c2-clean"
RUN=$(ls -dt "$C"/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
LOG="$RUN/console.log"
echo "run: $RUN"
echo "=== exception markers ==="
grep -nE 'Entering exception monitor|Exception>|assert|Assertion|BUG|panic' "$LOG" 2>/dev/null | head -10
echo
N=$(grep -nE 'Entering exception monitor|Exception>' "$LOG" 2>/dev/null | head -1 | cut -d: -f1)
if [ -n "$N" ]; then
  echo "=== 30 lines before / after line $N ==="
  sed -n "$((N-30)),$((N+30))p" "$LOG" | cut -c1-150
else
  echo "no exception marker in this run; tail 30:"
  tail -30 "$LOG" | cut -c1-150
fi
