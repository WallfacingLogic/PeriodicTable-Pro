#!/usr/bin/env bash
# 在 Kali 主机侧用 venv + aqt 下载 Qt 6.2.4（内核支持信号量）
set -e
apt-get install -y -qq python3-venv 2>&1 | tail -2
python3 -m venv /opt/aqt-venv
/opt/aqt-venv/bin/pip install -q aqtinstall 2>&1 | tail -3
mkdir -p /opt/qt-download
echo "=== downloading Qt 6.2.4 gcc_64 ==="
/opt/aqt-venv/bin/aqt install-qt linux desktop 6.2.4 gcc_64 -O /opt/qt-download
echo "=== done ==="
find /opt/qt-download -name Qt6Config.cmake | head -3
