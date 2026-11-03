#!/bin/bash
cd "$HOME/a7c2-qemu" || exit 1
RUN=$(ls -dt runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
LOG="$RUN/console.log"
ts() { grep -o '^\[ *[0-9]*\.[0-9]*\]' "$LOG" | tail -1 | tr -d '[] '; }
G1=$(ts); W1=$(date +%s)
sleep 20
G2=$(ts); W2=$(date +%s)
echo "guest timestamp: $G1 -> $G2   (delta $(echo "$G2 - $G1" | bc) s)"
echo "wall  seconds  : $W1 -> $W2   (delta $((W2-W1)) s)"
echo "guest/wall ratio: $(echo "scale=1; ($G2 - $G1) / ($W2 - $W1)" | bc)"
