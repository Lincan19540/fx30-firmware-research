#!/bin/bash
# Click helper for the a7c2 control window. ASCII only; window found by WM_CLASS.
export DISPLAY=:0
SHOT=/mnt/c/Users/Administrator/Desktop/shots
mkdir -p "$SHOT"

WID=$(xdotool search --classname 'camera_ui' 2>/dev/null | tail -1)
if [ -z "$WID" ]; then
  WID=$(xdotool search --class 'camera_ui' 2>/dev/null | tail -1)
fi
if [ -z "$WID" ]; then
  echo "no camera_ui window"; exit 1
fi

click() { xdotool mousemove --window "$WID" "$1" "$2" click 1; sleep 1; }

DOWN_X=1184; DOWN_Y=512
UP_X=1184;   UP_Y=399
LEFT_X=1095; LEFT_Y=456
RIGHT_X=1270; RIGHT_Y=456
ENTER_X=1184; ENTER_Y=456
MENU_X=1078;  MENU_Y=245

case "$1" in
  info)  echo "wid=$WID"; xwininfo -id "$WID" | head -6 ;;
  enter) click $ENTER_X $ENTER_Y ;;
  down)  click $DOWN_X $DOWN_Y ;;
  up)    click $UP_X $UP_Y ;;
  left)  click $LEFT_X $LEFT_Y ;;
  right) click $RIGHT_X $RIGHT_Y ;;
  menu)  click $MENU_X $MENU_Y ;;
  shot)  xwd -id "$WID" -silent | convert xwd:- "$SHOT/$2" && echo "saved $2 (wid=$WID)" ;;
  *) echo "usage: $0 info|enter|down|up|left|right|menu|shot <name>" ;;
esac
