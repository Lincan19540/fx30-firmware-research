#!/bin/bash
cd "$HOME/a7c2-qemu" || exit 1
echo "=== recorded hashes ==="
cat source/build-programs.sha256 2>/dev/null
echo
echo "=== actual ==="
sha256sum runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64 \
  runtime/sources/qemu-11.1.2/build-user/qemu-aarch64 \
  runtime/sources/qemu-tools/usr/lib/libfdt.so.1 runtime/sources/qemu-tools/usr/bin/dtc \
  runtime/analysis/qemu-virt-board/virt-packed.dtb 2>/dev/null
echo
echo "=== who verifies build-programs.sha256 ==="
grep -rn 'build-programs' --include='*.py' --include='*.sh' . 2>/dev/null | head -5
