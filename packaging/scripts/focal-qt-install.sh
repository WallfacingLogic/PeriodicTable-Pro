#!/usr/bin/env bash
# 用 aqtinstall 安装 Qt 6.2.4 到 chroot 内 /opt/Qt
# 通过 settings.ini 设 concurrency=1，避开 WSL 信号量限制
set -e
ROOT=/opt/focal-root
chroot "$ROOT" bash -c '
set -e
mkdir -p /opt/Qt /root/.config/aqt
cat > /root/.config/aqt/settings.ini <<EOF
[aqt]
concurrency = 1
EOF
echo "=== installed aqt settings ==="
cat /root/.config/aqt/settings.ini
echo "=== installing Qt 6.2.4 gcc_64 ==="
python3 -m aqt install-qt linux desktop 6.2.4 gcc_64 -O /opt/Qt
echo "=== installed ==="
ls /opt/Qt/
find /opt/Qt -name Qt6Config.cmake | head -3
'
