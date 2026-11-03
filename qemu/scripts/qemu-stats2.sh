#!/bin/bash
PID=$(pgrep -f '/tools/qemu-system-aarch64' | head -1)
[ -z "$PID" ] && PID=$(ps -eo pid,args --no-headers | grep 'qemu-system-aarch64 -machine' | grep -v bwrap | grep -v grep | awk '{print $1}' | head -1)
echo "real qemu pid: $PID"
ps -o pid,ppid,pcpu,pmem,rss,vsz,etime,nlwp,stat,comm -p "$PID"
echo
echo "=== top ==="
top -b -n1 -p "$PID" | tail -3
echo
echo "=== cgroup memory (if v2) ==="
cat /sys/fs/cgroup/system.slice/qemu* 2>/dev/null || true
echo
echo "=== smaps_rollup ==="
grep -E 'Rss|Pss|Anonymous' /proc/$PID/smaps_rollup 2>/dev/null | head -5
echo
echo "=== guest vs host ==="
free -h | head -2
echo
echo "=== threads (vCPU count) ==="
ls /proc/$PID/task | wc -l
