#!/bin/bash
# 从 buster(10) 的 Packages 索引精确下载 glibc-2.28 时代的运行库
set -e
W=/opt/deb10-libs
mkdir -p "$W"; cd "$W"
ARCH=http://archive.debian.org/debian
IDX=/tmp/buster-Packages

if [ ! -s "$IDX" ]; then
  echo "下载 buster 索引…"
  curl -sf "$ARCH/dists/buster/main/binary-amd64/Packages.gz" -o /tmp/p.gz
  gunzip -c /tmp/p.gz > "$IDX"
  wc -l "$IDX"
fi

get_pkg() {   # get_pkg <源包名>
  local name="$1"
  # 在索引里找 Package: name 段落，取 Filename
  local fn
  fn=$(awk -v pkg="$name" '
    /^Package: /{cur=$2}
    cur==pkg && /^Filename: /{print $2; exit}
  ' "$IDX")
  if [ -z "$fn" ]; then echo "  未找到 $name"; return 1; fi
  local deb; deb=$(basename "$fn")
  [ -f "$deb" ] && { echo "  已有 $deb"; return 0; }
  curl -sf "$ARCH/$fn" -o "$deb" && echo "  ✓ $deb"
}

for p in libpng16-16 libselinux1 libsystemd0 libblkid1 libmount1 libuuid1 liblzma5 \
         libgcrypt20 libgpg-error0 liblz4-1; do
  echo "== $p"; get_pkg "$p" || true
done

echo "=== 下载结果 ==="
ls -1 *.deb 2>/dev/null
