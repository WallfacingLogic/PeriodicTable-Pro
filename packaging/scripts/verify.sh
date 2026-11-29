#!/bin/bash
# 统一验证：便携包 / deb / 静态 exe 的依赖与渲染检查
# 用法: verify.sh <解压后的包目录>
set -euo pipefail
DIR="${1:?用法: verify.sh <包目录>}"
cd "$DIR"
export LD_LIBRARY_PATH="$PWD/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

echo "=== 1. ELF 缺失依赖检查 ==="
missing=0
for f in PeriodicTable lib/*.so* plugins/platforms/*.so plugins/imageformats/*.so; do
  [ -f "$f" ] || continue
  out=$(ldd "$f" 2>/dev/null | grep 'not found' || true)
  [ -n "$out" ] && { echo "$f:"; echo "$out"; missing=1; }
done
[ "$missing" -eq 0 ] && echo "OK: 无缺失依赖" || { echo "FAIL: 存在缺失依赖"; exit 1; }

echo "=== 2. GLIBC 上限检查（UOS 需 <= 2.28）==="
fail=0
for f in PeriodicTable lib/*.so* plugins/platforms/*.so; do
  [ -f "$f" ] || continue
  base=$(basename "$f")
  case "$base" in libc.so.6|libc-*.so|libm.so.6|libm-*.so|libpthread*|ld-linux*|libdl*|librt*|libresolv*) continue;; esac
  v=$(objdump -T "$f" 2>/dev/null | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -V | tail -1 || true)
  [ -z "$v" ] && continue
  case "$v" in GLIBC_2.29|GLIBC_2.3[0-9]|GLIBC_2.[4-9][0-9]) echo "TOO NEW: $base $v"; fail=1;; esac
done
[ "$fail" -eq 0 ] && echo "OK: 全部 <= 2.28" || { echo "FAIL"; exit 1; }

echo "=== 3. offscreen 渲染冒烟 ==="
CACHE=/tmp/pt-verify-$$
mkdir -p "$CACHE"
PT_LOG_FILE="$CACHE/app.log" QT_QPA_PLATFORM=offscreen \
  ./PeriodicTable --size 1280x720 --screenshot "$CACHE/smoke.png" 2>&1 | tail -3
if [ -s "$CACHE/smoke.png" ]; then
  echo "OK: 渲染成功 $CACHE/smoke.png"
  echo "--- app.log ---"; head -8 "$CACHE/app.log"
else
  echo "FAIL: 渲染失败"; tail -20 "$CACHE/app.log" 2>/dev/null; exit 1
fi

echo "=== 4. run.sh --check ==="
if [ -x run.sh ]; then ./run.sh --check 2>&1 | tail -6; fi

echo "ALL CHECKS PASSED"
