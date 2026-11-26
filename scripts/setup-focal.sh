#!/usr/bin/env bash
# 在 Kali WSL 中用 debootstrap 建立 Ubuntu 20.04 (focal, glibc 2.31) 构建环境
set -e
ROOT=/opt/focal-root
if [ -f "$ROOT/etc/os-release" ]; then
  echo "=== focal root already exists ==="
  . "$ROOT/etc/os-release"; echo "$PRETTY_NAME"; ldd --version 2>/dev/null | head -1 || true
  exit 0
fi
mkdir -p "$ROOT"
debootstrap --arch=amd64 focal "$ROOT" http://archive.ubuntu.com/ubuntu/
echo "=== focal bootstrapped ==="
chroot "$ROOT" bash -c '. /etc/os-release; echo $PRETTY_NAME; ldd --version | head -1'
