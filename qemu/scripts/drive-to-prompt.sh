#!/bin/bash
# Drive first-run up to the area/date prompt, stopping before it is confirmed.
UI=/mnt/c/Users/Administrator/Documents/deepseek-harness/default-workspace/staging/ui.sh
SHOT=/mnt/c/Users/Administrator/Desktop/shots

press() { bash "$UI" "$1" >/dev/null 2>&1; sleep 2; }

echo "1 language -> ENTER"
press enter
bash "$UI" shot 62-a11y.png

echo "2 accessibility -> ENTER"
press enter
bash "$UI" shot 63-privacy.png

echo "3 privacy -> ENTER"
press enter
bash "$UI" shot 64-creators.png

echo "4 creators -> DOWN, ENTER"
press down
press enter
bash "$UI" shot 65-bt.png

echo "5 bluetooth -> ENTER (cancel)"
press enter
sleep 2
bash "$UI" shot 66-prompt.png
echo "captured 66-prompt.png"
