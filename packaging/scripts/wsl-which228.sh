#!/bin/bash
cd /tmp/verify-tar/PeriodicTable-1.0.6-linux-x64
echo "=== 谁需要 GLIBC_2.28 ==="
for f in $(find lib -type f -name '*.so*'); do
  if objdump -T "$f" 2>/dev/null | grep -q 'GLIBC_2\.28'; then
    echo "  $f"
    objdump -T "$f" | grep -o 'GLIBC_2\.2[6-9]' | sort -u | tr '\n' ' '
    echo ""
  fi
done
echo ""
echo "=== 2.28 具体符号 ==="
for f in $(find lib -type f -name '*.so*'); do
  objdump -T "$f" 2>/dev/null | grep -E 'GLIBC_2\.2[78]\s'
done | head -20
