#!/bin/bash
# 用打包好的 run.sh 跑 --check / --diag（root）
set -e
R=/opt/focal-root
NAME=PeriodicTable-1.0.6-linux-x64
chroot "$R" /bin/bash -c '
set -e
PKG=/tmp/out/'"$NAME"'
export HOME=/tmp/pt-home
mkdir -p "$HOME"
echo "===== /run.sh --check ====="
"$PKG/run.sh" --check; echo "check rc=$?"
' 2>&1 | tail -45
