#!/bin/bash
# 在 glibc 2.28 下用真实 xcb（Xvfb）跑，验证图形路径而不只是 offscreen
set -e
GL=/opt/glibc228/root
STAGE=/tmp/pt-228
PKG="$STAGE/pkg"
LD_SO="$GL/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2"
chroot /opt/focal-root /bin/bash -c '
rm -f /tmp/pt-228/xcb.png
Xvfb :98 -screen 0 1440x900x24 >/tmp/xvfb98.log 2>&1 &
echo $! > /tmp/xvfb98.pid
sleep 2
' 
XPID=$(cat /opt/focal-root/tmp/xvfb98.pid)
export PT_LOG_FILE="$STAGE/xcb.log"
export HOME="$STAGE/home"
export QT_PLUGIN_PATH="$PKG/plugins"
export QT_QPA_PLATFORM=xcb
export QT_QPA_FONTDIR="$PKG/fonts"
export DISPLAY=:98
echo "=== glibc 2.28 + 真实 xcb ==="
"$LD_SO" --library-path "$GL/lib/x86_64-linux-gnu:$PKG/lib" \
  "$PKG/PeriodicTable" --size 1360x860 --hover 26 --screenshot "$STAGE/xcb.png" 2>&1 | tail -12
echo "rc=$?"
ls -lh "$STAGE/xcb.png" 2>/dev/null || echo "NO PNG"
kill "$XPID" 2>/dev/null || true
echo "=== 日志 ==="
tail -14 "$STAGE/xcb.log" 2>/dev/null || echo "(无日志)"
