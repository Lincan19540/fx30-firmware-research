#!/bin/bash
# timer-exp.sh <base_ns> - set the hwtimer base period in the extracted build tree and relink.
set -uo pipefail
STAGE=/home/a7c2/a7c2-qemu/source/build/qemu-JDO2LH
SRC="$STAGE/qemu-11.1.2/hw/timer/sony_hwtimer.c"
BASE="${1:-250}"

[ -f "$SRC.orig" ] || cp "$SRC" "$SRC.orig"
echo "--- before ---"
grep -n 'LL << (s->control' "$SRC"
PERL=$(command -v perl)
$PERL -pi -e "s/return \\d+LL << \\(s->control & 7\\);.*/return ${BASE}LL << (s->control \& 7); \/* experiment: ${BASE} ns *\//" "$SRC"
echo "--- after ---"
grep -n 'LL << (s->control' "$SRC"

cd "$STAGE/build" || exit 1
ninja -j8 qemu-system-aarch64 2>&1 | tail -4
install -m 0755 "$STAGE/build/qemu-system-aarch64" \
  /home/a7c2/a7c2-qemu/runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64
echo "installed $(stat -c %s /home/a7c2/a7c2-qemu/runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64) bytes"
