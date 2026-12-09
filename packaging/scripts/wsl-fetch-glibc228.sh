#!/bin/bash
# 取 Debian 10 (glibc 2.28) 的 libc6 包，抽出真正的 glibc 2.28 运行时，
# 用它自己的 ld.so 启动打包产物 —— 等价于在老 UOS(2.28) 上的加载路径。
set -e
WORK=/opt/glibc228
mkdir -p "$WORK"
cd "$WORK"

if [ ! -f libc6.deb ]; then
  # 先探测存档里可用的 buster libc6 版本
  BASE=http://archive.debian.org/debian/pool/main/g/glibc
  curl -sf "$BASE/" -o index.html || { echo "存档不可达"; exit 1; }
  DEB=$(grep -oE 'libc6_2\.28-[^"]*_amd64\.deb' index.html | sort -uV | tail -1)
  echo "选用: $DEB"
  [ -n "$DEB" ] || { echo "未找到 glibc 2.28 包"; exit 1; }
  curl -sf "$BASE/$DEB" -o libc6.deb
fi

rm -rf root
mkdir -p root
dpkg-deb -x libc6.deb root
echo "=== 解出的 glibc 版本 ==="
root/lib/x86_64-linux-gnu/libc.so.6 2>/dev/null | head -1 || true
strings -a root/lib/x86_64-linux-gnu/libc.so.6 | grep -m1 'GNU C Library' || true
echo "=== 最大 GLIBC 符号 ==="
objdump -T root/lib/x86_64-linux-gnu/libc.so.6 | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -uV | tail -1
