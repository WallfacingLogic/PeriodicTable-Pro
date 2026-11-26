#!/usr/bin/env bash
# 在 focal chroot 安装 X11 / fontconfig 开发库（Qt xcb 平台所需）
set -e
ROOT=/opt/focal-root
chroot "$ROOT" bash -c '
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq \
  libx11-dev libxcb1-dev libxkbcommon-x11-dev libxcb-xinerama0-dev \
  libxcb-image0-dev libxcb-icccm4-dev libxcb-keysyms1-dev libxcb-randr0-dev \
  libxcb-render-util0-dev libxcb-shape0-dev libxcb-sync-dev libxcb-xfixes0-dev \
  libxcb-cursor-dev libxcb-xkb-dev libxcb-util-dev \
  libgl1-mesa-dev libegl1-mesa-dev libfontconfig1-dev libfreetype6-dev \
  libdbus-1-dev libglib2.0-dev libzstd-dev libbrotli-dev libpng-dev \
  libinput-dev libts-dev libudev-dev 2>&1 | tail -6
echo "=== deps installed ==="
'
