#!/bin/bash
# Start the clean tree with the experiment build and measure boot time.
set -uo pipefail
pkill -f 'camera_ui.py' 2>/dev/null
pkill -f 'bodydata-launch.py' 2>/dev/null
pkill -f 'qemu-system-aarch64' 2>/dev/null
sleep 5

cd "$HOME/a7c2-clean" || exit 1
export DISPLAY=:0
T0=$(date +%s)
setsid nohup env DISPLAY=:0 GDK_BACKEND=x11 NO_AT_BRIDGE=1 \
  ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/clean-gui.log" 2>&1 < /dev/null &

W=""
for i in $(seq 1 90); do
  sleep 4
  W=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
  [ -n "$W" ] && break
done
echo "window after $(( $(date +%s) - T0 ))s: ${W:-none}"

# wait until the guest really shows a first-run screen (snapshot counter advancing)
for i in $(seq 1 60); do
  sleep 5
  N1=$(grep -c 'MENU_ROOT_READY' "$HOME/clean-gui.log" 2>/dev/null || true)
  RUN=$(ls -dt "$HOME"/a7c2-clean/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
  [ -f "$RUN/console.log" ] && grep -q 'IM_LAUNCH_PID' "$RUN/console.log" && break
done
echo "app launched after $(( $(date +%s) - T0 ))s total"
sleep 15
bash /mnt/c/Users/Administrator/Documents/deepseek-harness/default-workspace/staging/ui.sh shot 53-exp-boot.png
echo "windows: $(xdotool search --classname 'camera_ui' 2>/dev/null | wc -l)"
ps -eo pid,etime,rss,comm --no-headers | awk '$4 ~ /qemu-system/ {printf "qemu elapsed=%s rss=%dMB\n", $2, $3/1024}'
