#!/bin/bash
# 冒烟测试：不需要图形界面，验证二进制能启动、字体自检通过、能出图。
#
# 用法:
#   bash packaging/scripts/smoke-test.sh <解压后的包目录>
#
# 退出码:
#   0  全部通过
#   1  启动失败 / 字体自检未通过 / 渲染失败
set -uo pipefail

DIR="${1:?用法: smoke-test.sh <包目录>}"
BIN="$DIR/PeriodicTable"
[ -x "$BIN" ] || BIN="$DIR/run.sh"
[ -e "$BIN" ] || { echo "FAIL: 找不到 $BIN"; exit 1; }

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home"
export XDG_CACHE_HOME="$TMP/cache"
mkdir -p "$HOME" "$XDG_CACHE_HOME"

fail=0

echo "=== 1. --diag 能正常退出 ==="
QT_QPA_PLATFORM=offscreen "$BIN" --diag >/dev/null 2>&1
rc=$?
if [ $rc -eq 0 ]; then echo "  OK rc=0"; else echo "  FAIL rc=$rc"; fail=1; fi

echo "=== 2. 字体自检通过 ==="
LOG="$XDG_CACHE_HOME/periodic-table/app.log"
if grep -q '字体自检: 通过' "$LOG" 2>/dev/null; then
  echo "  OK $(grep -m1 '字体自检: 通过' "$LOG" | sed 's/.*字体自检/字体自检/')"
else
  echo "  FAIL 日志里没有通过记录"
  grep -E '字体自检|字形探测' "$LOG" 2>/dev/null | tail -3
  fail=1
fi

echo "=== 3. 离屏渲染出图 ==="
PNG="$TMP/smoke.png"
QT_QPA_PLATFORM=offscreen "$BIN" --size 800x600 --screenshot "$PNG" >/dev/null 2>&1
if [ -s "$PNG" ]; then
  echo "  OK $(stat -c%s "$PNG") 字节"
else
  echo "  FAIL 没有生成截图"
  fail=1
fi

echo ""
if [ $fail -eq 0 ]; then echo "冒烟测试通过"; exit 0; fi
echo "冒烟测试失败"; exit 1
