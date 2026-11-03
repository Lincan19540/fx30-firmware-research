#!/bin/bash
cd "$HOME/a7c2-qemu" || exit 1
RUN=$(ls -dt runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
LOG="$RUN/console.log"
echo "run: $RUN"
echo
echo "=== size sample 1 ==="
ls -l "$LOG"
S1=$(stat -c %s "$LOG")
L1=$(wc -l < "$LOG")
N1=$(tail -1 "$LOG")
echo "bytes=$S1 lines=$L1"
sleep 30
echo
echo "=== size sample 2 (30s later) ==="
ls -l "$LOG"
S2=$(stat -c %s "$LOG")
L2=$(wc -l < "$LOG")
N2=$(tail -1 "$LOG")
echo "bytes=$S2 lines=$L2"
echo "delta bytes=$((S2-S1))  delta lines=$((L2-L1))"
[ "$N1" = "$N2" ] && echo "last line UNCHANGED" || echo "last line CHANGED"
echo
echo "=== tail -40 ==="
tail -40 "$LOG"
