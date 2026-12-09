#!/bin/bash
# 探测 archive.debian.org 上 buster 各运行库包的可用版本
set -u
BASE=http://archive.debian.org/debian/pool/main
for d in libp/libpng1.6 libs/libselinux1 s/systemd u/util-linux libx/libx11; do
  echo "== $d"
  if curl -sf "$BASE/$d/" -o /tmp/idx.html; then
    grep -oE '[a-z0-9+.-]+_[0-9][^"]*_amd64\.deb' /tmp/idx.html | grep -v dbgsym | sort -uV | tail -4
  else
    echo "  FAIL"
  fi
done
