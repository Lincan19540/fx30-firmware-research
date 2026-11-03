#!/bin/bash
cd "$HOME/a7c2-qemu/runtime/analysis" || exit 1
echo "=== keys ==="
python3 -c "import menu_live; print(sorted(menu_live.KEYS))" 2>&1 | head -3
echo
echo "=== stop current instance ==="
pkill -f 'camera_ui.py' 2>/dev/null
pkill -f 'bodydata-launch.py' 2>/dev/null
pkill -f 'qemu-system-aarch64' 2>/dev/null
sleep 4
ps -eo pid,comm --no-headers | grep -E 'qemu-system|camera_ui' | grep -v grep || echo "clean"
echo
echo "=== start console ==="
rm -f "$HOME/console.log.out"
setsid nohup python3 menu_control.py --no-open --port 8791 > "$HOME/console.log.out" 2>&1 < /dev/null &
sleep 20
echo "--- console stdout ---"
cat "$HOME/console.log.out"
