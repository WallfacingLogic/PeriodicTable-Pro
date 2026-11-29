#!/usr/bin/env bash
# 验证便携包：解压、检查 glibc 要求、ldd 可解析、offscreen 渲染
set -e
PKG=$(find /mnt/c/Projects/C++ -name 'PeriodicTable-1.0.2-linux-x64.tar.gz' | head -1)
WORK=/tmp/pt-verify-portable
rm -rf "$WORK"; mkdir -p "$WORK"
tar -xzf "$PKG" -C "$WORK"
DIR="$WORK/PeriodicTable-1.0.2-linux-x64"
echo "=== PKG contents ==="
ls "$DIR"
echo "=== max GLIBC of all ELF ==="
for f in "$DIR/PeriodicTable" "$DIR"/lib/*.so* "$DIR"/plugins/*/*.so; do
  [ -f "$f" ] || continue
  m=$(objdump -T "$f" 2>/dev/null | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -V | tail -1)
  [ -n "$m" ] && printf '%s %s\n' "$m" "$(basename "$f")"
done | sort -V | tail -10
echo "=== ldd (should be all found) ==="
cd "$DIR"
LD_LIBRARY_PATH="$DIR/lib" ldd PeriodicTable 2>&1 | grep -i 'not found' || echo "ALL DEPENDENCIES RESOLVED"
echo "=== offscreen render test ==="
chmod +x run.sh
QT_QPA_PLATFORM=offscreen ./run.sh --size 1280x720 --screenshot /tmp/pt-portable-test.png 2>&1 | tail -5 || true
ls -lh /tmp/pt-portable-test.png 2>/dev/null || echo "no screenshot (app may need display args)"
