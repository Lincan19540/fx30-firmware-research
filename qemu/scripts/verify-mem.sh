#!/bin/bash
cd "$HOME/a7c2-qemu" || exit 1
echo "=== files mentioning 24576 ==="
grep -rn "24576" --include="*.sh" --include="*.py" . 2>/dev/null | head -20
echo "count: $(grep -rn '24576' --include='*.sh' --include='*.py' . 2>/dev/null | wc -l)"
echo
echo "=== memory_config assignments ==="
grep -rn "memory_config" --include="*.sh" . 2>/dev/null | head -20
echo
echo "=== -m value used at qemu invocation ==="
grep -n 'memory_config\|-m "' runtime/analysis/qemu-kernel-probe.sh | head -20
