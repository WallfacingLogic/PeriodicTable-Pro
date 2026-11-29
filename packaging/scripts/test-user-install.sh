#!/usr/bin/env bash
# 以普通用户完整测试用户级安装/运行/卸载（无需 root）
set -e
PKG=$(find /mnt/c/Projects/C++ -name 'PeriodicTable-1.0.2-linux-x64.tar.gz' | head -1)
DIST=/home/logic/pt-user-test
rm -rf "$DIST" ~/.local/bin/PeriodicTable ~/.local/share/applications/periodic-table.desktop ~/.local/periodic-table
mkdir -p "$DIST"
tar -xzf "$PKG" -C "$DIST"
DIR="$DIST/PeriodicTable-1.0.2-linux-x64"
echo "=== whoami: $(whoami) ==="
cd "$DIR"
echo "=== install (no root) ==="
bash install-user.sh 2>&1 | tail -6
echo "=== check installed files ==="
ls -la ~/.local/bin/PeriodicTable ~/.local/share/applications/periodic-table.desktop 2>&1
echo "=== desktop Exec line ==="
grep '^Exec=' ~/.local/share/applications/periodic-table.desktop
echo "=== run installed launcher (offscreen) ==="
QT_QPA_PLATFORM=offscreen ~/.local/bin/PeriodicTable --size 800x600 --screenshot /tmp/user-install-test.png 2>&1 | tail -2 || true
ls -lh /tmp/user-install-test.png 2>/dev/null || echo "NO SCREENSHOT"
echo "=== uninstall (no root) ==="
bash uninstall-user.sh 2>&1 | tail -3
ls ~/.local/bin/PeriodicTable 2>&1 || echo "launcher removed OK"
