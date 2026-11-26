#!/usr/bin/env bash
# 在 focal chroot 内安装编译工具与 Qt6
set -e
ROOT=/opt/focal-root
chroot "$ROOT" bash -c '
set -e
export DEBIAN_FRONTEND=noninteractive
echo "=== apt sources ==="
cat > /etc/apt/sources.list <<EOF
deb http://archive.ubuntu.com/ubuntu focal main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu focal-updates main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu focal-security main restricted universe multiverse
EOF
apt-get update -qq
echo "=== build tools ==="
apt-get install -y -qq build-essential cmake ninja-build pkg-config git curl ca-certificates python3 python3-pip 2>&1 | tail -5
echo "=== Qt6 via apt (focal has qt6 in universe?) ==="
apt-cache search '^qt6-base' 2>/dev/null | head -5 || true
apt-cache policy qt6-base-dev 2>/dev/null | head -5 || true
'
