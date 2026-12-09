#!/bin/bash
# 统计打包产物"没有自带"的依赖：只把 pkg/lib 当作搜索路径，看还剩哪些库要系统提供
set -e
PKG=/opt/focal-root/tmp/out/PeriodicTable-1.0.6-linux-x64
echo "=== 包内未提供的依赖（需系统提供）==="
{
  for f in "$PKG/PeriodicTable" "$PKG"/lib/*.so* "$PKG"/plugins/platforms/*.so "$PKG"/plugins/imageformats/*.so; do
    [ -f "$f" ] || continue
    LD_LIBRARY_PATH="$PKG/lib" ldd "$f" 2>/dev/null
  done
} | awk '/=>/ {print $1}' | sort -u > /tmp/all_deps.txt
ls "$PKG/lib" | sort -u > /tmp/have.txt
comm -23 /tmp/all_deps.txt /tmp/have.txt
