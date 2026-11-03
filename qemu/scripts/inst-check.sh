#!/bin/bash
D="$HOME/a7c2-qemu/runtime/analysis/camera-instances"
echo "=== camera-instances ==="
ls -la "$D" 2>/dev/null
echo
echo "=== default contents (depth 2) ==="
find "$D/default" -maxdepth 2 2>/dev/null | head -20
echo
echo "=== seed-setting template ==="
ls -la "$HOME/a7c2-qemu/runtime/analysis/menu-root/seed-setting" 2>/dev/null | head -10
echo
echo "=== app log inside guest (im.log is /dev/null by design) ==="
RUN=$(ls -dt "$HOME"/a7c2-qemu/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
grep -c 'GUI_MODEL_BEGIN' "$RUN/console.log" 2>/dev/null | sed 's/^/GUI_MODEL_BEGIN count: /'
grep -nE 'IM_LAUNCH_PID|bootin|im\.elf' "$RUN/console.log" 2>/dev/null | tail -5
