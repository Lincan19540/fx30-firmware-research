#!/bin/bash
cd "$HOME/a7c2-qemu" || exit 1
RUN=$(ls -dt runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
echo "run: $RUN"
echo "console lines: $(wc -l < "$RUN/console.log" 2>/dev/null)"
echo "--- markers ---"
for m in MENU_ROOT_READY 'Kernel panic' 'GUI_MODEL_BEGIN'; do
  echo "$m: $(grep -c "$m" "$RUN/console.log" 2>/dev/null)"
done
echo "--- last 6 lines ---"
tail -6 "$RUN/console.log" 2>/dev/null
echo "--- qemu running? ---"
pgrep -af 'qemu-system-aarch64' | head -2
