#!/bin/bash
# Experiment: timer 250->8000 ns and wait timeouts 30/90 -> 300, in the CLEAN tree only.
set -uo pipefail
CLEAN="$HOME/a7c2-clean"
OLD="$HOME/a7c2-qemu"
DIFF="$HOME/experiment-diff.txt"

{
  echo "=== experiment diff $(date -Is) ==="
} > "$DIFF"

echo "########## 1. copy build stage into the clean tree ##########"
mkdir -p "$CLEAN/source/build"
if [ ! -d "$CLEAN/source/build/qemu-JDO2LH" ]; then
  cp -a "$OLD/source/build/qemu-JDO2LH" "$CLEAN/source/build/"
fi
STAGE="$CLEAN/source/build/qemu-JDO2LH"
SRC="$STAGE/qemu-11.1.2/hw/timer/sony_hwtimer.c"
echo "stage: $STAGE"
du -sh "$STAGE" | cut -f1

echo
echo "########## 2. patch timer 250 -> 8000 ##########"
[ -f "$SRC.orig" ] || cp "$SRC" "$SRC.orig"
echo "--- before ---" | tee -a "$DIFF"
grep -n 's->control & 7' "$SRC" | tee -a "$DIFF"
perl -pi -e 's/return \d+LL << \(s->control & 7\);.*/return 8000LL << (s->control \& 7); \/* experiment: 8000 ns *\//' "$SRC"
echo "--- after ---" | tee -a "$DIFF"
grep -n 's->control & 7' "$SRC" | tee -a "$DIFF"

echo
echo "########## 3. rebuild and install into the clean runtime ##########"
cd "$STAGE/build" || exit 1
ninja -j8 qemu-system-aarch64 2>&1 | tail -3
install -m 0755 "$STAGE/build/qemu-system-aarch64" "$CLEAN/runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64"
echo "installed: $(stat -c %s "$CLEAN/runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64") bytes"

echo
echo "########## 4. patch wait timeouts in the clean menu_live.py ##########"
LIVE="$CLEAN/runtime/analysis/menu_live.py"
cp -n "$LIVE" "$LIVE.orig"
grep -n 'timeout=30\|timeout=90' "$LIVE" | tee -a "$DIFF"
perl -pi -e 's/(def wait_initial_model_commit\(proc, console, timeout=)30/${1}300/' "$LIVE"
perl -pi -e 's/(def serial_command\(proc, console, command, timeout=)90/${1}300/' "$LIVE"
echo "--- after ---" | tee -a "$DIFF"
grep -n 'timeout=300' "$LIVE" | tee -a "$DIFF"
echo "diff saved to $DIFF"
