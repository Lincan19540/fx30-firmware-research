#!/bin/bash
RUN=$(ls -dt "$HOME"/a7c2-qemu/runtime/analysis/menu-runs/*/ 2>/dev/null | head -1)
echo "run=$RUN"
ls -la "$RUN" 2>/dev/null | head -30
echo "--- files changed in last 5 min ---"
find "$RUN" -newermt '-5 minutes' -type f 2>/dev/null | head -12
echo "--- any frame/image files anywhere in run ---"
find "$RUN" -type f \( -name '*.ppm' -o -name '*.png' -o -name '*frame*' -o -name '*.bin' \) 2>/dev/null | head -12
