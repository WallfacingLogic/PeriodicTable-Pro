#!/usr/bin/env bash
# 全新 Ubuntu 环境验证：便携包解压即用 + 用户级安装（无需 root）
set -e
PKG=$(find /mnt/c/Projects/C++ -name 'PeriodicTable-1.0.2-linux-x64.tar.gz' | head -1)
DEB=$(find /mnt/c/Projects/C++ -name 'periodictable-pro_1.0.2_amd64.deb' | head -1)
echo "=== OS ==="; . /etc/os-release; echo "$PRETTY_NAME"; ldd --version | head -1
echo "=== deb control ==="; dpkg-deb -f "$DEB" Depends 2>/dev/null || echo "no dpkg-deb"
WORK=/tmp/pt-cleanroom; rm -rf "$WORK"; mkdir -p "$WORK"
tar -xzf "$PKG" -C "$WORK"
DIR="$WORK/PeriodicTable-1.0.2-linux-x64"
echo "=== 1) extract & run directly (offscreen) ==="
cd "$DIR"
QT_QPA_PLATFORM=offscreen ./run.sh --size 800x600 --screenshot /tmp/cleanroom1.png 2>&1 | tail -2 || true
ls -lh /tmp/cleanroom1.png 2>/dev/null || echo "FAIL direct run"
echo "=== 2) user install (no root) ==="
bash install-user.sh 2>&1 | tail -4
QT_QPA_PLATFORM=offscreen ~/.local/bin/PeriodicTable --size 800x600 --screenshot /tmp/cleanroom2.png 2>&1 | tail -2 || true
ls -lh /tmp/cleanroom2.png 2>/dev/null || echo "FAIL installed run"
echo "=== 3) uninstall ==="
bash uninstall-user.sh 2>&1 | tail -2
echo "=== ALL DONE ==="
