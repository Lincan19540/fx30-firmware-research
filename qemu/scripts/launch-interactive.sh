#!/bin/bash
cd "$HOME/a7c2-qemu" || exit 1
setsid nohup ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/run-interactive.log" 2>&1 < /dev/null &
sleep 15
echo "--- processes ---"
ps -eo pid,etime,comm --no-headers | grep -Ei 'qemu-system|python3' | grep -v grep | head -5
echo "--- start log ---"
tail -8 "$HOME/run-interactive.log"
RUN=$(ls -dt runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
echo "--- run dir: $RUN ---"
if [ -n "$RUN" ] && [ -f "$RUN/console.log" ]; then
  echo "console lines: $(wc -l < "$RUN/console.log")"
  grep -c 'MENU_ROOT_READY' "$RUN/console.log" | sed 's/^/MENU_ROOT_READY count: /'
fi
