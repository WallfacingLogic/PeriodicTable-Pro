#!/usr/bin/env bash
# 通过 Qt 官方源安装 Qt 6.2 LTS 到 focal chroot
set -e
ROOT=/opt/focal-root
chroot "$ROOT" bash -c '
set -e
export DEBIAN_FRONTEND=noninteractive
echo "=== add Qt apt repo ==="
apt-get install -y -qq gnupg lsb-release software-properties-common 2>&1 | tail -3
# Qt 6.2 for focal from Qt official PPA-style repo
curl -fsSL https://download.qt.io/official_releases/qt/6.2/6.2.4/qt-everywhere-src-6.2.4.tar.xz -o /dev/null 2>/dev/null && echo "source tarball reachable" || echo "no source tarball"
# Try Qt 6.2 apt repo
add-apt-repository -y ppa:beineri/opt-qt-6.2.4-focal 2>&1 | tail -10 || echo "PPA failed"
apt-get update -qq 2>&1 | tail -5
apt-cache policy qt6-base-dev 2>/dev/null | head -10 || true
'
