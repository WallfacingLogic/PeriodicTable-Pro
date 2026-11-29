#!/usr/bin/env bash
# 验证 .deb：解包检查 control 依赖、二进制 glibc、并模拟安装到临时 root
set -e
DEB=$(find /mnt/c/Projects/C++ -name 'periodictable-pro_1.0.2_amd64.deb' | head -1)
echo "DEB=$DEB"
echo "=== control ==="
dpkg-deb -f "$DEB" Depends Version
echo "=== extract & check binary glibc ==="
W=/tmp/pt-deb-verify; rm -rf "$W"; mkdir -p "$W"
dpkg-deb -x "$DEB" "$W"
echo "binary max GLIBC:"
objdump -T "$W/usr/lib/periodic-table/PeriodicTable" 2>/dev/null | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -uV | tail -3
echo "Qt6Core max GLIBC:"
objdump -T "$W/usr/lib/periodic-table/lib/libQt6Core.so.6" 2>/dev/null | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -uV | tail -3
echo "=== layout ==="
find "$W/usr/lib/periodic-table" -maxdepth 1 -type d | sort
echo "libs count: $(ls "$W/usr/lib/periodic-table/lib"/*.so* 2>/dev/null | wc -l)"
echo "plugins: $(find "$W/usr/lib/periodic-table/plugins" -name '*.so' 2>/dev/null | wc -l)"
echo "=== offscreen run from deb payload ==="
cd "$W/usr/lib/periodic-table"
QT_QPA_PLATFORM=offscreen ./run.sh --size 800x600 --screenshot /tmp/deb-test.png 2>&1 | tail -2 || true
ls -lh /tmp/deb-test.png 2>/dev/null || echo "no screenshot"
