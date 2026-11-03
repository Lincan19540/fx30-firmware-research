#!/bin/bash
OLD="$HOME/a7c2-qemu/runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64"
NEW="$HOME/a7c2-clean/runtime/sources/qemu-11.1.2/build-sony-ui/qemu-system-aarch64"
for f in "$OLD" "$NEW"; do
  printf '%s\n  sha=%s\n  size=%s\n' "$f" "$(sha256sum "$f" | cut -d' ' -f1)" "$(stat -c %s "$f")"
done
echo "recorded build-programs.sha256:"
head -1 "$HOME/a7c2-qemu/source/build-programs.sha256"
