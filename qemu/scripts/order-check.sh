#!/bin/bash
RUN=$(ls -dt "$HOME"/a7c2-clean/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
echo "run: $RUN"
echo "=== DATE_CLOCK / UDATE / IM_LAUNCH order ==="
grep -nE 'DATE_CLOCK|IM_LAUNCH_PID|UDATE_INSMOD|udate\.ko|seed-date-clock' "$RUN/console.log" 2>/dev/null | head -25
echo
echo "=== first line numbers only ==="
for k in UDATE_INSMOD DATE_CLOCK_INIT OK IM_LAUNCH_PID; do
  ln=$(grep -nE "$k" "$RUN/console.log" 2>/dev/null | head -1 | cut -d: -f1)
  echo "$k -> line ${ln:-none}"
done
