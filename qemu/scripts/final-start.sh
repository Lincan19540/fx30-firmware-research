#!/bin/bash
# final-start.sh - set memory_config to 20480, launch, and collect evidence.
cd "$HOME/a7c2-qemu" || exit 1
sed -i 's/^  memory_config=[0-9]*$/  memory_config=20480/' runtime/analysis/qemu-kernel-probe.sh
echo "=== memory_config ==="
grep -n 'memory_config=' runtime/analysis/qemu-kernel-probe.sh
echo
rm -f "$HOME/start.log"
echo "=== launching (150s) ==="
timeout 150 ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/start.log" 2>&1
echo "start.sh rc=$?"
echo
RUN=$(ls -dt runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
echo "run dir: $RUN"
echo
echo "===== start.sh stdout (first 40 lines) ====="
head -40 "$HOME/start.log"
echo
echo "===== guest kernel cmdline / bootargs ====="
grep -m5 -n "cmdline\|Machine model\|Memory:" "$RUN/console.log" 2>/dev/null || echo "(not found)"
echo
echo "===== guest console: last 10 lines ====="
tail -10 "$RUN/console.log" 2>/dev/null
echo
echo "===== markers ====="
echo "kernel panic count : $(grep -c 'Kernel panic' "$RUN/console.log" 2>/dev/null)"
echo "shell prompt       : $(grep -c '^/ # ' "$RUN/console.log" 2>/dev/null)"
echo "MENU_ROOT_READY    : $(grep -c 'MENU_ROOT_READY' "$RUN/console.log" 2>/dev/null)"
echo "MENU_DIAG_...:0    : $(grep -c 'MENU_DIAG_COMMAND_DONE.*:0$' "$RUN/console.log" 2>/dev/null)"
echo "GUI_MODEL export   : $(grep -c 'GUI_MODEL_BEGIN' "$RUN/console.log" 2>/dev/null)"
