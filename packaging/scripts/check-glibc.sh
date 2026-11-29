#!/usr/bin/env bash
# 检查自包含包内所有 ELF 要求的最低 GLIBC 版本
PKG=$(find /mnt/c/Projects/C++ -name 'PeriodicTable-v*-linux-x64.tar.gz' 2>/dev/null | sort -V | tail -1)
echo "PKG=$PKG"
WORK=/tmp/pt-glibc-check
rm -rf "$WORK"; mkdir -p "$WORK"
tar -xzf "$PKG" -C "$WORK"
DIR=$(find "$WORK" -maxdepth 1 -type d -name 'PeriodicTable-*' | head -1)
echo "PKG_DIR=$DIR"
echo "=== 各 ELF 要求的最高 GLIBC 符号 ==="
for f in "$DIR/PeriodicTable" "$DIR"/lib/*.so* "$DIR"/lib/plugins/platforms/*.so; do
  [ -f "$f" ] || continue
  max=$(objdump -T "$f" 2>/dev/null | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -V | tail -1)
  printf '%s: %s\n' "$(basename "$f")" "$max"
done | sort -t: -k2 -V | tail -40
echo "=== Qt6Core 最低要求 ==="
objdump -T "$DIR/lib/libQt6Core.so.6" 2>/dev/null | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -uV | head -3
