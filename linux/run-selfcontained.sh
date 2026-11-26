#!/usr/bin/env bash
# 元素周期表 Pro：自包含启动器。无需 root、Qt 或系统中文包。
# 失败时输出具体原因；--check 可做无窗口诊断。
# 解析符号链接真实路径（用户安装后 ~/.local/bin/PeriodicTable 是 run.sh 的软链）
SELF="$0"
while [ -L "$SELF" ]; do
  L="$(readlink "$SELF")"
  case "$L" in /*) SELF="$L";; *) SELF="$(dirname "$SELF")/$L";; esac
done
DIR="$(CDPATH= cd -- "$(dirname -- "$SELF")" && pwd)"
export LD_LIBRARY_PATH="$DIR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export QT_PLUGIN_PATH="$DIR/plugins"
export QT_QPA_PLATFORM_PLUGIN_PATH="$DIR/plugins/platforms"
export QT_QPA_FONTDIR="$DIR/fonts"
export QT_LOGGING_RULES="${QT_LOGGING_RULES:-qt.qpa.*=false}"
CACHE_BASE="${XDG_CACHE_HOME:-$HOME/.cache}/periodic-table"
if ! mkdir -p "$CACHE_BASE" 2>/dev/null; then
  CACHE_BASE="/tmp/periodic-table-$(id -u)"
  mkdir -p "$CACHE_BASE" || exit 1
fi
CONF="$CACHE_BASE/fonts.conf"
cat > "$CONF" <<EOF
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "fonts.dtd">
<fontconfig>
  <dir>$DIR/fonts</dir>
  <dir>/usr/share/fonts</dir>
  <dir>/usr/local/share/fonts</dir>
  <cachedir>$CACHE_BASE/fontcache</cachedir>
  <match target="pattern">
    <test qual="any" name="family"><string>sans-serif</string></test>
    <edit name="family" mode="prepend" binding="strong"><string>Noto Sans CJK SC</string></edit>
  </match>
</fontconfig>
EOF
export FONTCONFIG_FILE="$CONF"

check_elf() {
  command -v ldd >/dev/null 2>&1 || return 0
  find "$DIR/lib" "$DIR/plugins" -type f -name '*.so*' -print | while IFS= read -r f; do
    ldd "$f" 2>/dev/null | grep 'not found' | sed "s|^|$f: |"
  done
  ldd "$DIR/PeriodicTable" 2>/dev/null | grep 'not found'
}

if [ "${1:-}" = "--check" ]; then
  echo "程序目录: $DIR"
  echo "系统: $(uname -srm)"
  echo "glibc: $(getconf GNU_LIBC_VERSION 2>/dev/null || echo unknown)"
  echo "DISPLAY=${DISPLAY:-未设置}"
  echo "WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-未设置}"
  echo "启动日志: $CACHE_BASE/launch.log"
  MISSING="$(check_elf)"
  if [ -n "$MISSING" ]; then printf '%s\n' "$MISSING"; exit 1; fi
  echo "动态库检查通过。开始无窗口渲染检查……"
  QT_QPA_PLATFORM=offscreen "$DIR/PeriodicTable" --size 1280x720 \
    --screenshot "$CACHE_BASE/self-check.png"
  rc=$?
  if [ "$rc" -eq 0 ] && [ -s "$CACHE_BASE/self-check.png" ]; then
    echo "检查通过: $CACHE_BASE/self-check.png"
  else
    echo "渲染检查失败，退出码: $rc"
  fi
  exit "$rc"
fi

# 默认 xcb，以覆盖 UOS/Deepin 常见的 X11 桌面；显式平台参数优先。
if [ -z "${QT_QPA_PLATFORM:-}" ] && [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
  echo "未检测到图形显示服务。请在 UOS 图形桌面的终端中运行。"
  echo "无窗口检查: $DIR/run.sh --check"
  exit 1
fi
if [ -z "${QT_QPA_PLATFORM:-}" ]; then export QT_QPA_PLATFORM=xcb; fi

LOG="$CACHE_BASE/launch.log"
{
  echo "[$(date '+%F %T')] platform=$QT_QPA_PLATFORM display=${DISPLAY:-} wayland=${WAYLAND_DISPLAY:-}"
  "$DIR/PeriodicTable" "$@"
} >>"$LOG" 2>&1 &
pid=$!
sleep 2
if ! kill -0 "$pid" 2>/dev/null; then
  wait "$pid"; rc=$?
  # rc==0 表示程序主动正常退出（如 --screenshot 渲染一帧后退），不算失败
  if [ "$rc" -ne 0 ]; then
    echo "程序启动失败（退出码 $rc）。诊断信息："
    tail -n 25 "$LOG"
    echo "完整日志: $LOG"
  fi
  exit "$rc"
fi
wait "$pid"
