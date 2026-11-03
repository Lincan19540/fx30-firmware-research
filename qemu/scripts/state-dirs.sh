#!/bin/bash
cd "$HOME/a7c2-qemu/runtime/analysis" || exit 1
echo "=== camera-instances ==="
ls -la camera-instances 2>/dev/null || echo "(none)"
echo "=== top-level dirs with setting/instance/checkpoint ==="
find . -maxdepth 3 \( -iname '*setting*' -o -iname '*checkpoint*' -o -iname '*instance*' \) 2>/dev/null | grep -v menu-runs | head -15
echo "=== run dirs count ==="
ls -d menu-runs/*/ 2>/dev/null | wc -l
