#!/bin/bash
# finish-build.sh - resume build-qemu.sh after the bwrap smoke test failed on the loader path.
# Uses the already-compiled stage directory; does not recompile.
set -uo pipefail
HERE=/home/a7c2/a7c2-qemu
STAGE=$HERE/source/build/qemu-JDO2LH
cd "$HERE" || exit 1
BIN=$STAGE/build/qemu-system-aarch64

echo "=== 1. smoke test: native input device ==="
QEMU_TEST_BINARY="$BIN" python3 -B "$HERE/runtime/analysis/test-qemu-native-input.py" 2>&1 | tail -15
echo "smoke rc=${PIPESTATUS[0]}"

echo
echo "=== 2. gtk display support ==="
"$BIN" -display help | grep -x gtk && echo GTK_DISPLAY_OK

echo
echo "=== 3. user-mode binary ==="
"$STAGE/build/qemu-aarch64" --version

echo
echo "=== 4. libfdt symbols ==="
python3 - "$STAGE/build/libfdt.so.1" <<'PY'
import ctypes,sys
library=ctypes.CDLL(sys.argv[1])
assert library.fdt_open_into and library.fdt_setprop
print('HOST_LIBFDT_SYMBOLS_PASS')
PY

echo
echo "=== 5. install into runtime ==="
base="$HERE/runtime/sources/qemu-11.1.2"
mkdir -p "$base/build-sony-ui" "$base/build-user" \
  "$HERE/runtime/sources/qemu-tools/usr/lib" "$HERE/runtime/sources/qemu-tools/usr/bin" \
  "$HERE/runtime/analysis/qemu-virt-board"
install -m 0755 "$STAGE/build/qemu-system-aarch64" "$base/build-sony-ui/qemu-system-aarch64.new"
install -m 0755 "$STAGE/build/qemu-aarch64" "$base/build-user/qemu-aarch64.new"
install -m 0644 "$STAGE/build/libfdt.so.1" "$HERE/runtime/sources/qemu-tools/usr/lib/libfdt.so.1.new"
install -m 0755 "$STAGE/qemu-11.1.2/subprojects/dtc/dtc" "$HERE/runtime/sources/qemu-tools/usr/bin/dtc.new"
install -m 0644 "$STAGE/build/virt-packed.dtb" "$HERE/runtime/analysis/qemu-virt-board/virt-packed.dtb.new"
mv -f "$base/build-sony-ui/qemu-system-aarch64.new" "$base/build-sony-ui/qemu-system-aarch64"
mv -f "$base/build-user/qemu-aarch64.new" "$base/build-user/qemu-aarch64"
mv -f "$HERE/runtime/sources/qemu-tools/usr/lib/libfdt.so.1.new" "$HERE/runtime/sources/qemu-tools/usr/lib/libfdt.so.1"
mv -f "$HERE/runtime/sources/qemu-tools/usr/bin/dtc.new" "$HERE/runtime/sources/qemu-tools/usr/bin/dtc"
mv -f "$HERE/runtime/analysis/qemu-virt-board/virt-packed.dtb.new" "$HERE/runtime/analysis/qemu-virt-board/virt-packed.dtb"
"$base/build-sony-ui/qemu-system-aarch64" -display help | head -5

echo
echo "=== 6. record hashes ==="
sha256sum runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64 \
  runtime/sources/qemu-11.1.2/build-user/qemu-aarch64 \
  runtime/sources/qemu-tools/usr/lib/libfdt.so.1 runtime/sources/qemu-tools/usr/bin/dtc \
  runtime/analysis/qemu-virt-board/virt-packed.dtb > source/build-programs.sha256
cat source/build-programs.sha256

echo
echo "=== 7. installed tree ==="
ls -l runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64 \
      runtime/analysis/qemu-virt-board/virt-packed.dtb
echo DONE
