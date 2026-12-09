#!/bin/bash
# 在 focal chroot 内装 xvfb 并用真实 xcb 平台跑一次（root）
set -e
R=/opt/focal-root
cp /etc/resolv.conf "$R/etc/resolv.conf" 2>/dev/null || true
chroot "$R" /bin/bash -c '
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
export DEBIAN_FRONTEND=noninteractive
if ! command -v Xvfb >/dev/null; then
  apt-get update -qq 2>&1 | tail -3
  apt-get install -y -qq --no-install-recommends xvfb x11-utils 2>&1 | tail -5
fi
Xvfb --version 2>&1 | head -2
' 2>&1 | tail -12
