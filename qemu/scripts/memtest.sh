#!/bin/bash
# memtest.sh <MB> - temporarily set memory_config, run the emulator, show the guest console tail.
MB="$1"
cd "$HOME/a7c2-qemu" || exit 1
cp runtime/analysis/qemu-kernel-probe.sh /tmp/probe.orig
sed -i "s/^  memory_config=[0-9]*$/  memory_config=$MB/" runtime/analysis/qemu-kernel-probe.sh
echo "memory_config now: $(grep -n '^  memory_config=' runtime/analysis/qemu-kernel-probe.sh)"
rm -f "$HOME/start-$MB.log"
timeout 90 ./start.sh --bodydata incoming/bodydata/BODYDATA.DAT > "$HOME/start-$MB.log" 2>&1
echo "rc=$?"
RUN=$(ls -dt runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
echo "run: $RUN"
if [ -n "$RUN" ] && [ -f "$RUN/console.log" ]; then
  echo "=== console.log: last 15 ==="
  tail -15 "$RUN/console.log"
  echo "=== markers ==="
  grep -c "Kernel panic" "$RUN/console.log" | sed 's/^/panic_count=/'
  grep -m3 -n "Freeing unused\|initramfs\|/ #\|MENU" "$RUN/console.log" || true
fi
cp /tmp/probe.orig runtime/analysis/qemu-kernel-probe.sh
echo "restored: $(grep -n '^  memory_config=' runtime/analysis/qemu-kernel-probe.sh)"
