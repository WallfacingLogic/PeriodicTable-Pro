#!/usr/bin/env bash
# 把 Kali 下载的 Qt 6.2.4 复制进 focal chroot，并检查关键模块
set -e
SRC=/opt/qt-download/6.2.4/gcc_64
DST=/opt/focal-root/opt/Qt/6.2.4/gcc_64
mkdir -p "$DST"
cp -a "$SRC"/. "$DST"/
echo "=== key modules in chroot ==="
for m in Qt6Core Qt6Gui Qt6Widgets Qt6XcbQpa; do
  f=$(find "$DST/lib" -name "lib${m}.so*" 2>/dev/null | head -1)
  echo "$m: ${f:-MISSING}"
done
echo "=== Qt6Config ==="
find "$DST" -name Qt6Config.cmake | head -1
chroot /opt/focal-root bash -c "ldd --version | head -1"
