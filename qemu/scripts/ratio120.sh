#!/bin/bash
cd "$HOME/a7c2-qemu" || exit 1
RUN=$(ls -dt "$HOME"/a7c2-qemu/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
LOG="$RUN/console.log"
echo "run: $RUN"
ts() { grep -oE '^\[ *[0-9]+\.[0-9]+\]' "$LOG" | tail -1 | tr -d '[] '; }
G1=$(ts); W1=$(date +%s)
echo "t0 guest=$G1"
sleep 120
G2=$(ts); W2=$(date +%s)
echo "t1 guest=$G2  wall_delta=$((W2-W1))"
awk -v a="$G1" -v b="$G2" -v w="$((W2-W1))" 'BEGIN{ if (w>0 && b>a) printf "guest/wall ratio = %.2f\n", (b-a)/w; else print "no new guest timestamps" }'
echo "--- tail 6 ---"
tail -6 "$LOG"
