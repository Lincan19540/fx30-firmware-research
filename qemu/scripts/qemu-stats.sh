#!/bin/bash
PID=$(pgrep -f 'qemu-system-aarch64' | head -1)
echo "qemu pid: $PID"
echo
echo "=== -serial / -monitor / -display tokens in the real cmdline ==="
tr '\0' ' ' < /proc/$PID/cmdline | tr ' ' '\n' | grep -n -A1 -E '^-serial$|^-monitor$|^-display$' | head -20
echo
echo "=== full cmdline (serial+display portion) ==="
tr '\0' ' ' < /proc/$PID/cmdline | sed 's/.*\(-device ramfb\)/\1/' | cut -c1-400
echo
echo "=== top -b -n1 ==="
top -b -n1 -p "$PID" | tail -4
echo
echo "=== ps ==="
ps -o pid,pcpu,pmem,rss,vsz,etime,nlwp,comm -p "$PID"
echo
echo "=== host memory ==="
free -h
