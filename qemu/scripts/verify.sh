#!/bin/bash
# verify.sh - final evidence run for the a7c2-qemu environment.
cd "$HOME/a7c2-qemu" || exit 1

echo "===== free -h ====="
free -h
echo
echo "===== nproc ====="
nproc
echo
echo "===== df -h / ====="
df -h /
echo
echo "===== python3 tools/check-source.py ====="
python3 tools/check-source.py 2>&1
echo "rc=$?"
echo
echo "===== ./tools/check-host.sh ====="
./tools/check-host.sh 2>&1
echo "rc=$?"
echo
echo "===== ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT --prepare-only ====="
./start.sh --bodydata incoming/bodydata/BODYDATA.DAT --prepare-only 2>&1
echo "rc=$?"
