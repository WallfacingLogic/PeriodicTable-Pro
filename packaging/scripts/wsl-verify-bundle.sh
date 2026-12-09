#!/bin/bash
# 在 focal chroot 内用打包产物自检：offscreen 渲染 + --diag（root）
set -e
R=/opt/focal-root
NAME=PeriodicTable-1.0.6-linux-x64
chroot "$R" /bin/bash -c '
set -e
PKG=/tmp/out/'"$NAME"'
export LD_LIBRARY_PATH="$PKG/lib"
export QT_PLUGIN_PATH="$PKG/plugins"
export QT_QPA_PLATFORM=offscreen
export QT_QPA_FONTDIR="$PKG/fonts"
rm -rf /tmp/pt-cache2 && mkdir -p /tmp/pt-cache2
export PT_LOG_FILE=/tmp/pt-cache2/app.log
echo "=== 缺失依赖 ==="
ldd "$PKG/PeriodicTable" | grep "not found" || echo none
echo "=== 渲染自检 ==="
"$PKG/PeriodicTable" --size 1280x720 --screenshot /tmp/pt-cache2/shot.png
echo "rc=$?"
ls -lh /tmp/pt-cache2/shot.png
echo "=== 诊断 ==="
"$PKG/PeriodicTable" --diag | head -20
'
