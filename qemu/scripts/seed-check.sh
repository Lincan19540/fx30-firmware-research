#!/bin/bash
RUN=$(ls -dt "$HOME"/a7c2-qemu/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
LOG="$RUN/console.log"
echo "run: $RUN  ($(wc -l < "$LOG") lines)"
echo "=== date / clock / seed related ==="
grep -nE 'date-clock|DATE_CLOCK|seed|BY_BOOT|SYSTEM_ERROR|system error|系统出错' "$LOG" 2>/dev/null | tail -20
echo
echo "=== last 25 lines (non-base64) ==="
tail -40 "$LOG" | grep -vE '^[A-Za-z0-9+/]{60,}' | tail -25
