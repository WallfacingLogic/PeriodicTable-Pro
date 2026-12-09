#!/bin/bash
# 在 focal chroot 内实测：offscreen 渲染 + 依赖解析（root）
set -e
R=/opt/focal-root
chroot "$R" /bin/bash -c '
set -e
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
export QT_QPA_PLATFORM=offscreen
export QT_PLUGIN_PATH=/opt/Qt/6.2.4/gcc_64/plugins
export LD_LIBRARY_PATH=/opt/Qt/6.2.4/gcc_64/lib
rm -rf /tmp/pt-cache && mkdir -p /tmp/pt-cache
echo "=== ldd 缺失项 ==="
ldd /tmp/pt-build/PeriodicTable | grep "not found" || echo "none"
echo "=== 启动渲染 ==="
PT_LOG_FILE=/tmp/pt-cache/app.log /tmp/pt-build/PeriodicTable --size 1280x720 --screenshot /tmp/pt-cache/smoke.png
echo "rc=$?"
ls -l /tmp/pt-cache/smoke.png 2>/dev/null || echo "NO PNg"
echo "=== 日志 ==="
cat /tmp/pt-cache/app.log 2>/dev/null | head -30
'
