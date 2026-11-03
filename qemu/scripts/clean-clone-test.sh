#!/bin/bash
# Decisive test: fresh clone, reuse only the pinned build artifacts, run the GUI.
set -uo pipefail

echo "########## 1. *.img / SD artifacts in the old tree ##########"
cd "$HOME/a7c2-qemu" || exit 1
find . \( -name '*.img' -o -name '*.qcow2' -o -name 'card*' \) -type f 2>/dev/null | while read -r f; do
  printf '%s  %s  %s\n' "$(stat -c '%y' "$f" | cut -c1-19)" "$(stat -c %s "$f")" "$f"
done | sort | head -25

echo
echo "########## 2. clean clone ##########"
cd "$HOME" || exit 1
rm -rf a7c2-clean
if timeout 240 git clone --depth 1 https://github.com/chocotan/a7c2-qemu.git a7c2-clean 2>&1 | tail -3; then
  echo "clone ok"
else
  echo "clone FAILED"; exit 1
fi
mkdir -p a7c2-clean/incoming/bodydata
cp a7c2-qemu/incoming/bodydata/BODYDATA.DAT a7c2-clean/incoming/bodydata/
echo "bodydata: $(stat -c %s a7c2-clean/incoming/bodydata/BODYDATA.DAT) bytes"

echo
echo "########## 3. prepare-only in the clean tree ##########"
cd a7c2-clean || exit 1
./start.sh --bodydata incoming/bodydata/BODYDATA.DAT --prepare-only 2>&1 | tail -8

echo
echo "########## 4. copy pinned build artifacts (no rebuild) ##########"
rm -rf runtime/sources
cp -a "$HOME/a7c2-qemu/runtime/sources" runtime/sources
mkdir -p runtime/analysis/qemu-virt-board
cp "$HOME/a7c2-qemu/runtime/analysis/qemu-virt-board/virt-packed.dtb" runtime/analysis/qemu-virt-board/
ls -l runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64 | awk '{print $5, $9}'

echo
echo "########## 5. start GUI ##########"
export DISPLAY=:0
setsid nohup env DISPLAY=:0 GDK_BACKEND=x11 NO_AT_BRIDGE=1 \
  ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/clean-gui.log" 2>&1 < /dev/null &

WID=""
for i in $(seq 1 45); do
  sleep 4
  WID=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
  [ -n "$WID" ] && break
done
if [ -z "$WID" ]; then
  echo "no window; log:"; tail -15 "$HOME/clean-gui.log"; exit 1
fi
echo "window $WID after $((i*4))s; waiting 60s for boot"
sleep 60
xdotool windowactivate --sync "$WID" 2>/dev/null
xwd -id "$WID" -silent | convert xwd:- /mnt/c/Users/Administrator/Desktop/shots/47-clean-clone.png
echo "captured 47-clean-clone.png"
