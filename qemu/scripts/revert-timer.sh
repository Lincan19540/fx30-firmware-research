#!/bin/bash
set -uo pipefail
STAGE=/home/a7c2/a7c2-qemu/source/build/qemu-JDO2LH
SRC="$STAGE/qemu-11.1.2/hw/timer/sony_hwtimer.c"
if [ -f "$SRC.orig" ]; then
  cp "$SRC.orig" "$SRC"
  echo "restored .c from .orig"
fi
grep -n 's->control & 7' "$SRC"
cd "$STAGE/build" || exit 1
ninja -j8 qemu-system-aarch64 2>&1 | tail -3
install -m 0755 "$STAGE/build/qemu-system-aarch64" \
  /home/a7c2/a7c2-qemu/runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64
echo "installed $(stat -c %s /home/a7c2/a7c2-qemu/runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64) bytes"
