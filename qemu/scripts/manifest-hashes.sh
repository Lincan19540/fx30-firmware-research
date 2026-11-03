#!/bin/bash
# Which QEMU binary did each run use? Read the per-run runtime-manifest.json.
for tree in "$HOME/a7c2-qemu" "$HOME/a7c2-clean"; do
  echo "########## $tree ##########"
  for d in $(ls -dt "$tree"/runtime/analysis/menu-runs/*/ 2>/dev/null | tac); do
    M="$d/runtime-manifest.json"
    [ -f "$M" ] || continue
    H=$(python3 - "$M" <<'PY' 2>/dev/null
import json,sys
m=json.load(open(sys.argv[1]))
files=m.get('files') or {}
for k,v in files.items():
    if k.endswith('qemu-system-aarch64'):
        print((v.get('sha256') if isinstance(v,dict) else v)[:16]); break
PY
)
    T=$(stat -c '%y' "$d" | cut -c1-19)
    printf '%s  run=%-14s qemu=%s\n' "$T" "$(basename "$d")" "${H:-?}"
  done
done
