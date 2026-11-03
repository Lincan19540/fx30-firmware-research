#!/bin/bash
# wsl-setup.sh - clone a7c2-qemu, install the pinned QEMU source, run both checks,
# adjust memory_config, place BODYDATA.DAT and run --prepare-only.
# Run as the normal user inside Ubuntu-24.04.
set -uo pipefail

STAGE=/mnt/c/Users/Administrator/Documents/deepseek-harness/default-workspace/staging
BODYDATA_SRC=/mnt/c/Users/Administrator/Downloads/a7c2.DAT
PROJ="$HOME/a7c2-qemu"

say() { printf '\n########## %s ##########\n' "$*"; }

say '1. repo'
if [ -d "$PROJ/.git" ]; then
  echo "already cloned"
else
  if timeout 150 git clone --depth 1 https://github.com/chocotan/a7c2-qemu.git "$PROJ" 2>&1; then
    echo "git clone OK"
  else
    echo "git clone failed or too slow -> copying verified tree from staging"
    mkdir -p "$PROJ"
    cp -a "$STAGE/repo/a7c2-qemu-main/." "$PROJ/"
  fi
fi
cd "$PROJ" || exit 1

say '2. qemu-11.1.2.tar.xz'
mkdir -p source/vendor
if [ ! -f source/vendor/qemu-11.1.2.tar.xz ]; then
  cp "$STAGE/qemu-11.1.2.tar.xz" source/vendor/qemu-11.1.2.tar.xz
fi
echo "size:   $(stat -c %s source/vendor/qemu-11.1.2.tar.xz)  (expect 141815216)"
echo "sha256: $(sha256sum source/vendor/qemu-11.1.2.tar.xz | cut -d' ' -f1)"

say '3. python3 tools/check-source.py'
python3 tools/check-source.py
echo "check-source exit=$?"

say '4. ./tools/check-host.sh'
./tools/check-host.sh
echo "check-host exit=$?"

say '5. memory_config 24576 -> 19456'
sed -i 's/memory_config=24576/memory_config=19456/' runtime/analysis/qemu-kernel-probe.sh
grep -n 'memory_config=' runtime/analysis/qemu-kernel-probe.sh

say '6. BODYDATA.DAT'
mkdir -p incoming/bodydata
cp "$BODYDATA_SRC" incoming/bodydata/BODYDATA.DAT
echo "size:   $(stat -c %s incoming/bodydata/BODYDATA.DAT)"
echo "sha256: $(sha256sum incoming/bodydata/BODYDATA.DAT | cut -d' ' -f1)"

say '7. ./start.sh --prepare-only'
./start.sh --bodydata incoming/bodydata/BODYDATA.DAT --prepare-only
echo "prepare exit=$?"

say 'DONE'
