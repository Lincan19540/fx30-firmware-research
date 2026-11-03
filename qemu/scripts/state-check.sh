#!/bin/bash
RUN=$(ls -dt "$HOME"/a7c2-qemu/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
echo "run=$RUN"
echo "=== tail 12 ==="
tail -12 "$RUN/console.log" 2>/dev/null
echo
echo "=== markers ==="
for m in MENU_ROOT_READY GUI_MODEL_BEGIN ramfb-viewer "BOOTIN" "MENU_READY"; do
  printf '%-18s %s\n' "$m" "$(grep -c "$m" "$RUN/console.log" 2>/dev/null)"
done
echo
echo "=== qmp socket holders ==="
ss -x 2>/dev/null | grep qmp.sock | head -5
echo
echo "=== processes ==="
ps -eo pid,comm --no-headers | grep -E 'qemu-system|python3' | head -5
