#!/bin/bash
# 把 buster(glibc 2.28) 版运行库解出，并校验其最大 GLIBC 符号 <= 2.28
set -e
W=/opt/deb10-libs
OUT="$W/root"
rm -rf "$OUT"; mkdir -p "$OUT"
cd "$W"
for d in *.deb; do
  dpkg-deb -x "$d" "$OUT"
done
echo "=== 解出的库 ==="
find "$OUT" -name '*.so*' -type f | sed "s|$OUT||" | sort
echo
echo "=== 每个库的最大 GLIBC 需求 ==="
find "$OUT" -name '*.so*' -type f | sort | while read -r f; do
  m=$(objdump -T "$f" 2>/dev/null | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -uV | tail -1)
  printf '  %-46s %s\n' "$(basename "$f")" "${m:-无}"
done
