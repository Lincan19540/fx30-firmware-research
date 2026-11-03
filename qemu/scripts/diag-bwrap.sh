#!/bin/bash
BIN=/home/a7c2/a7c2-qemu/source/build/qemu-JDO2LH/build/qemu-system-aarch64
echo "=== binary ==="
ls -l "$BIN" 2>/dev/null || echo "binary missing"
echo "interpreter: $(readelf -l "$BIN" 2>/dev/null | grep -o '/lib[^]]*' | head -1)"
echo
echo "=== loader paths on host ==="
ls -l /lib64/ld-linux-x86-64.so.2 2>&1
ls -l /usr/lib/ld-linux-x86-64.so.2 2>&1
ls -l /usr/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2 2>&1
echo
echo "=== try the same bwrap invocation ==="
bwrap --unshare-all --die-with-parent --ro-bind /usr /usr \
  --symlink usr/lib /lib --symlink usr/lib /lib64 \
  --ro-bind "$BIN" /qemu --dev /dev --proc /proc /qemu --version 2>&1 | head -5
echo "rc=$?"
echo
echo "=== variant: bind the real lib dirs instead ==="
bwrap --unshare-all --die-with-parent --ro-bind /usr /usr --ro-bind /lib /lib --ro-bind /lib64 /lib64 \
  --ro-bind "$BIN" /qemu --dev /dev --proc /proc /qemu --version 2>&1 | head -5
echo "rc=$?"
