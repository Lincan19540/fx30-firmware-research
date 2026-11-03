#!/bin/bash
# start-test.sh - launch the emulator, capture the first 40 and last 10 lines.
cd "$HOME/a7c2-qemu" || exit 1
rm -f "$HOME/start.log"
timeout 150 ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/start.log" 2>&1
rc=$?
echo "start.sh rc=$rc (124 = killed by timeout after 150s)"
echo
echo "===== HEAD 40 ====="
head -40 "$HOME/start.log"
echo
echo "===== TAIL 10 ====="
tail -10 "$HOME/start.log"
echo
echo "===== markers ====="
grep -n "bootargs\|MENU_ROOT_READY\|-m 19456\|/ #\|Error\|error\|denied\|bwrap" "$HOME/start.log" | head -20
