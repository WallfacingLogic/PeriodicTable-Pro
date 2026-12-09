#!/bin/bash
# 关键验证：用 Debian 10 的真实 glibc 2.28（含其 ld.so）启动打包产物。
# 等价于在 glibc 2.28 的老 UOS / Deepin 上运行。
set -e
GL=/opt/glibc228/root
PKG=/opt/focal-root/tmp/out/PeriodicTable-1.0.6-linux-x64
STAGE=/tmp/pt-228
rm -rf "$STAGE"; mkdir -p "$STAGE"
cp -r "$PKG" "$STAGE/pkg"
PKG2="$STAGE/pkg"

LD_SO="$GL/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2"
echo "=== 目标 loader ==="
"$LD_SO" --version | head -1

export PT_LOG_FILE="$STAGE/app.log"
export HOME="$STAGE/home"; mkdir -p "$HOME"
export QT_PLUGIN_PATH="$PKG2/plugins"
export QT_QPA_PLATFORM=offscreen
export QT_QPA_FONTDIR="$PKG2/fonts"
# 关键：glibc 2.28 必须是唯一的 libc。
# LD_LIBRARY_PATH 里只给 glibc 2.28 的目录 + 包里的 lib；
# 不掺任何宿主目录，才能证明"目标机只提供 glibc 2.28"时也能起来。
echo
echo "=== 用 glibc 2.28 加载并渲染（仅 glibc2.28 + 包内库）==="
"$LD_SO" --library-path "$GL/lib/x86_64-linux-gnu:$PKG2/lib" \
  "$PKG2/PeriodicTable" --size 1280x720 --screenshot "$STAGE/shot.png" 2>&1 | tail -20
rc=${PIPESTATUS[0]}
echo "rc=$rc"
ls -lh "$STAGE/shot.png" 2>/dev/null || echo "NO PNG"
echo "=== 日志 ==="
tail -30 "$STAGE/app.log" 2>/dev/null || echo "(无日志)"
