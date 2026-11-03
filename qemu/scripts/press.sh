#!/bin/bash
# press.sh <key> <count> [shotname]
UI=/mnt/c/Users/Administrator/Documents/deepseek-harness/default-workspace/staging/ui.sh
KEY="$1"; N="${2:-1}"; SHOT="$3"
i=0
while [ "$i" -lt "$N" ]; do
  bash "$UI" "$KEY" >/dev/null 2>&1
  i=$((i+1))
done
sleep 2
if [ -n "$SHOT" ]; then bash "$UI" shot "$SHOT"; fi
