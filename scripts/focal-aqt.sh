#!/usr/bin/env bash
# 在 focal chroot 中用 aqtinstall 安装 Qt 6.2.4 (gcc_64, 兼容 glibc 2.31)
set -e
ROOT=/opt/focal-root
chroot "$ROOT" bash -c '
set -e
export DEBIAN_FRONTEND=noninteractive
echo "=== pip install aqtinstall ==="
python3 -m pip install -q aqtinstall 2>&1 | tail -5
echo "=== list Qt 6.2.x ==="
python3 -m aqt list-qt linux desktop --arch gcc_64 2>&1 | grep "^6.2" | tail -10 || true
'
