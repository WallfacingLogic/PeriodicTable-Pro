#!/bin/bash
# 打出最终 tar.gz（保留可执行位），输出到 Windows 侧 dist/
set -e
NAME=PeriodicTable-1.0.6-linux-x64
OUT=/opt/focal-root/tmp/out
DEST="/mnt/c/Projects/C++/元素周期表/dist"

cd "$OUT"
echo "=== 清理无用的 .debug / 缓存 ==="
find "$NAME" -name '*.debug' -delete 2>/dev/null || true
rm -rf "$NAME"/__pycache__ 2>/dev/null || true

echo "=== 打包 ==="
rm -f "$DEST/$NAME.tar.gz"
tar --owner=0 --group=0 --numeric-owner -czf "$DEST/$NAME.tar.gz" "$NAME"
ls -lh "$DEST/$NAME.tar.gz"
echo "=== 条目数 / 结构 ==="
tar -tzf "$DEST/$NAME.tar.gz" | wc -l
tar -tzf "$DEST/$NAME.tar.gz" | head -8
echo "=== 校验：包内无符号链接、无绝对路径 ==="
tar -tvzf "$DEST/$NAME.tar.gz" | grep -c '^l' || echo "0 个符号链接"
