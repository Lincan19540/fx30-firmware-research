#!/bin/bash
# Bisect step A: remove ONLY menu-runs from the poisoned clean tree, restart, capture.
set -uo pipefail
C="$HOME/a7c2-clean"
cd "$C" || exit 1

echo "########## write-burst after the assert ##########"
find runtime/analysis/camera-instances runtime/analysis/menu-runs -newermt "-40 minutes" -type f 2>/dev/null \
  | head -20 | while read -r f; do printf '%s  %s\n' "$(stat -c '%y' "$f" | cut -c1-19)" "$f"; done
echo "--- counts ---"
echo "camera-instances files: $(find runtime/analysis/camera-instances -type f 2>/dev/null | wc -l)"
echo "menu-runs files:        $(find runtime/analysis/menu-runs -type f 2>/dev/null | wc -l)"

echo
echo "########## TEST A: delete menu-runs only ##########"
pkill -f 'camera_ui.py' 2>/dev/null
pkill -f 'qemu-system-aarch64' 2>/dev/null
sleep 4
rm -rf runtime/analysis/menu-runs
echo "menu-runs removed; camera-instances kept: $(find runtime/analysis/camera-instances -type f 2>/dev/null | wc -l) files"

export DISPLAY=:0
setsid nohup env DISPLAY=:0 GDK_BACKEND=x11 NO_AT_BRIDGE=1 \
  ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/testA.log" 2>&1 < /dev/null &

for i in $(seq 1 45); do
  sleep 4
  W=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
  [ -n "$W" ] && break
done
echo "window: ${W:-none} after $((i*4))s"
sleep 55
xwd -id "$W" -silent | convert xwd:- /mnt/c/Users/Administrator/Desktop/shots/54-testA.png
echo "captured 54-testA.png"
