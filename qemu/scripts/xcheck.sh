#!/bin/bash
export DISPLAY=:0
echo "=== X server reachable? ==="
xdpyinfo >/dev/null 2>&1 && echo "X OK" || echo "X DOWN"
echo "=== wslg dir ==="
ls /mnt/wslg 2>/dev/null | head -3
echo "=== distro uptime ==="
uptime
echo "=== recent dmesg (oom/kill) ==="
dmesg 2>/dev/null | tail -5
