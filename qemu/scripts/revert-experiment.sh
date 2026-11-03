#!/bin/bash
# Revert the experiment: restore original timer constant and wait timeouts, rebuild, reinstall.
set -uo pipefail
C="$HOME/a7c2-clean"
STAGE="$C/source/build/qemu-JDO2LH"
SRC="$STAGE/qemu-11.1.2/hw/timer/sony_hwtimer.c"
LIVE="$C/runtime/analysis/menu_live.py"

echo "=== revert timer ==="
if [ -f "$SRC.orig" ]; then cp "$SRC.orig" "$SRC"; fi
grep -n 's->control & 7' "$SRC"

echo "=== revert timeouts ==="
if [ -f "$LIVE.orig" ]; then cp "$LIVE.orig" "$LIVE"; fi
grep -n 'timeout=30\|timeout=90' "$LIVE" | head -3

echo "=== rebuild ==="
cd "$STAGE/build" || exit 1
ninja -j8 qemu-system-aarch64 2>&1 | tail -2
install -m 0755 "$STAGE/build/qemu-system-aarch64" "$C/runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64"
echo "installed: $(stat -c %s "$C/runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64") bytes (original 113753928)"
