#!/bin/bash
# Assemble a portable a7c2-qemu package: source, pinned tarball, prebuilt binaries,
# scripts, docs, screenshots, logs. Firmware is NOT included by design.
set -uo pipefail
SRC="$HOME/a7c2-clean"
A7="$HOME/a7c2-qemu"
PKG="$HOME/pkg"
W=/mnt/c/Users/Administrator/Documents/deepseek-harness/default-workspace

rm -rf "$PKG"
mkdir -p "$PKG"/{code,prebuilt,docs,scripts,shots,logs}

echo "== 1. source tree (no .git / runtime / source build) =="
tar -C "$SRC" -cf - \
  --exclude='./.git' --exclude='./runtime' --exclude='./source/build' \
  --exclude='./source/vendor/*.tar.xz' --exclude='./validation/tmp' . \
  | tar -C "$PKG/code" -xf -
du -sh "$PKG/code"

echo "== 2. pinned QEMU tarball =="
mkdir -p "$PKG/code/source/vendor"
if [ -f "$A7/source/vendor/qemu-11.1.2.tar.xz" ]; then
  cp "$A7/source/vendor/qemu-11.1.2.tar.xz" "$PKG/code/source/vendor/"
  echo "  $(stat -c %s "$PKG/code/source/vendor/qemu-11.1.2.tar.xz") bytes"
fi

echo "== 3. prebuilt QEMU binaries (optional, skip the 40 min build) =="
cp -a "$SRC/runtime/sources" "$PKG/prebuilt/sources"
cp -a "$SRC/source/build-programs.sha256" "$PKG/prebuilt/" 2>/dev/null || true
du -sh "$PKG/prebuilt"

echo "== 4. scripts =="
cp "$W"/staging/*.sh "$PKG/scripts/" 2>/dev/null
cp "$W"/staging/*.ps1 "$PKG/scripts/" 2>/dev/null
cp "$W"/staging/*.py "$PKG/scripts/" 2>/dev/null
cp "$W"/*.ps1 "$PKG/scripts/" 2>/dev/null
md5sum "$PKG/scripts"/* 2>/dev/null | wc -l | sed 's/^/  script files: /'

echo "== 5. docs =="
cp "$W/a7c2-qemu-安装指北.md" "$PKG/docs/" 2>/dev/null
cp "$W/a7c2-issue-final.md" "$PKG/docs/issue-日期界面必炸.md" 2>/dev/null
cp "$W/staging/STATUS.md" "$PKG/docs/STATUS.md" 2>/dev/null
cp "$W/natural"* "$PKG/docs/" 2>/dev/null || true

echo "== 6. screenshots =="
cp /mnt/c/Users/Administrator/Desktop/shots/*.png "$PKG/shots/" 2>/dev/null || true
ls "$PKG/shots" | wc -l | sed 's/^/  shots: /'

echo "== 7. logs =="
cp "$W"/diagnose-*.log "$PKG/logs/" 2>/dev/null || true
cp "$W"/camera-usb-*.log "$PKG/logs/" 2>/dev/null || true
cp "$HOME/experiment-diff.txt" "$PKG/logs/" 2>/dev/null || true

echo "== 8. total =="
du -sh "$PKG"
