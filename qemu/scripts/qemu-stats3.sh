#!/bin/bash
echo "=== all processes whose comm starts with qemu ==="
ps -eo pid,ppid,pcpu,pmem,rss,vsz,etime,nlwp,stat,comm --no-headers | awk '$NF ~ /^qemu-system/ || $NF ~ /^qemu-aarch/'
echo
PID=$(ps -eo pid,comm --no-headers | awk '$2 ~ /^qemu-system/ {print $1}' | head -1)
echo "selected pid: $PID"
if [ -n "$PID" ]; then
  echo
  echo "=== ps detail ==="
  ps -o pid,ppid,pcpu,pmem,rss,vsz,etime,nlwp,stat,comm -p "$PID"
  echo
  echo "=== top -b -n1 (2 samples for %CPU) ==="
  top -b -n2 -d1 -p "$PID" | tail -4
  echo
  echo "=== smaps_rollup ==="
  grep -E '^Rss|^Pss|^Anonymous' /proc/$PID/smaps_rollup 2>/dev/null
  echo
  echo "=== cumulative CPU seconds ==="
  awk '{print "utime="$14" stime="$15" (ticks, /100 = seconds)"}' /proc/$PID/stat 2>/dev/null
  echo
  echo "=== threads ==="
  echo "threads: $(ls /proc/$PID/task | wc -l)"
fi
echo
echo "=== memory ==="
free -h | head -3
