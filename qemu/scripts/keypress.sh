#!/bin/bash
# Send real key events to the a7c2 window: keypress.sh <keysym> [count]
export DISPLAY=:0
WID=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
[ -z "$WID" ] && { echo "no window"; exit 1; }
KEY="$1"; N="${2:-1}"
xdotool windowactivate --sync "$WID" 2>/dev/null
sleep 0.3
i=0
while [ "$i" -lt "$N" ]; do
  xdotool key --clearmodifiers --window "$WID" "$KEY"
  sleep 0.8
  i=$((i+1))
done
echo "sent $KEY x$N to $WID"
