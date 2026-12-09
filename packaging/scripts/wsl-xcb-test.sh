#!/bin/bash
# 用真实 xcb 平台（Xvfb 虚拟显示）跑打包产物，并截图验证中文渲染（root）
set -e
R=/opt/focal-root
NAME=PeriodicTable-1.0.6-linux-x64
chroot "$R" /bin/bash -c '
set -e
PKG=/tmp/out/'"$NAME"'
rm -rf /tmp/pt-xcb && mkdir -p /tmp/pt-xcb
export LD_LIBRARY_PATH="$PKG/lib"
export QT_PLUGIN_PATH="$PKG/plugins"
export QT_QPA_PLATFORM_PLUGIN_PATH="$PKG/plugins/platforms"
export QT_QPA_FONTDIR="$PKG/fonts"
export PT_LOG_FILE=/tmp/pt-xcb/app.log
export PT_LOG_LEVEL=0
unset QT_QPA_PLATFORM
echo "=== 启动 Xvfb ==="
Xvfb :99 -screen 0 1440x900x24 >/tmp/pt-xcb/xvfb.log 2>&1 &
XPID=$!
sleep 2
export DISPLAY=:99
xdpyinfo >/dev/null 2>&1 && echo "X server OK" || { echo "X FAIL"; cat /tmp/pt-xcb/xvfb.log; exit 1; }
echo "=== 真实 xcb 运行 + 截图 ==="
"$PKG/PeriodicTable" --size 1360x860 --hover 26 --screenshot /tmp/pt-xcb/xcb.png
rc=$?
echo "rc=$rc"
kill $XPID 2>/dev/null || true
ls -lh /tmp/pt-xcb/xcb.png 2>/dev/null || echo "NO PNG"
echo "=== 日志尾部 ==="
tail -22 /tmp/pt-xcb/app.log
' 2>&1
