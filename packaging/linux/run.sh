#!/usr/bin/env bash
# 元素周期表 Pro：自包含启动器（老 UOS / Deepin / 麒麟，glibc >= 2.17）
# 无需 root、无需系统 Qt、无需系统中文字体。
#
# 日志位置：
#   应用日志  $CACHE_BASE/app.log      （程序自身写入，含 Qt 警告与崩溃栈）
#   启动日志  $CACHE_BASE/launch.log   （启动器记录，stderr 重定向）
#
# 用法：
#   ./run.sh                 正常启动（图形界面）
#   ./run.sh --check         无窗口自检：依赖 + 渲染 + 字体，打印日志尾部
#   ./run.sh --diag          只打印环境诊断（系统/glibc/字体/显示），不显示窗口
#   ./run.sh --version       打印版本
#
# 解析符号链接真实路径（安装到 ~/.local/bin 后是软链）
SELF="$0"
while [ -L "$SELF" ]; do
  L="$(readlink "$SELF")"
  case "$L" in /*) SELF="$L";; *) SELF="$(dirname "$SELF")/$L";; esac
done
DIR="$(CDPATH= cd -- "$(dirname -- "$SELF")" && pwd)"

# 注意：绝不 export LD_LIBRARY_PATH。
# 本包带有 libselinux/libsystemd 等系统库的老版本，一旦全局导出，
# 系统自带工具（sed/find/ldd…）也会加载它们，出现
# "libselinux.so.1: no version information available"，甚至直接崩溃。
# 因此只在启动本程序时按命令临时指定。
LIBPATH="$DIR/lib"
export QT_PLUGIN_PATH="$DIR/plugins"
export QT_QPA_PLATFORM_PLUGIN_PATH="$DIR/plugins/platforms"
export QT_QPA_FONTDIR="$DIR/fonts"
export QT_LOGGING_RULES="${QT_LOGGING_RULES:-qt.qpa.*=false}"

# 用自带库启动程序（唯一需要 LD_LIBRARY_PATH 的地方）
run_app() {
  LD_LIBRARY_PATH="$LIBPATH${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" "$DIR/PeriodicTable" "$@"
}

# 日志目录：优先 XDG 缓存，不可写时退到 /tmp（U盘只读、HOME 不可写的老系统）
CACHE_BASE="${XDG_CACHE_HOME:-$HOME/.cache}/periodic-table"
if ! mkdir -p "$CACHE_BASE" 2>/dev/null || [ ! -w "$CACHE_BASE" ]; then
  CACHE_BASE="/tmp/periodic-table-$(id -u)"
  mkdir -p "$CACHE_BASE" 2>/dev/null || CACHE_BASE="$DIR/logs"
  mkdir -p "$CACHE_BASE" 2>/dev/null || CACHE_BASE="/tmp"
fi
export PT_LOG_FILE="$CACHE_BASE/app.log"
export PT_LOG_LEVEL="${PT_LOG_LEVEL:-1}"

# 字体配置：把自带字体目录排在系统字体之前，并强制 sans-serif 用 Noto CJK
CONF="$CACHE_BASE/fonts.conf"
cat > "$CONF" 2>/dev/null <<EOF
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
  <match target="pattern">
    <test qual="any" name="family"><string>sans</string></test>
    <edit name="family" mode="prepend" binding="strong"><string>Noto Sans CJK SC</string></edit>
  </match>
</fontconfig>
EOF
[ -s "$CONF" ] && export FONTCONFIG_FILE="$CONF"

# 缺库扫描：只看"not found"，输出可读中文提示
check_elf() {
  command -v ldd >/dev/null 2>&1 || return 0
  # ldd 对每个文件都需要库路径，用 env 单次指定（不污染当前 shell）
  find "$DIR/lib" "$DIR/plugins" -type f -name '*.so*' -print 2>/dev/null | while IFS= read -r f; do
    LD_LIBRARY_PATH="$LIBPATH" ldd "$f" 2>/dev/null | grep 'not found' \
      | sed "s|^|  $(basename "$f"): |"
  done
  LD_LIBRARY_PATH="$LIBPATH" ldd "$DIR/PeriodicTable" 2>/dev/null | grep 'not found' \
    | sed 's|^|  PeriodicTable: |'
  return 0
}

banner() {
  echo "元素周期表 Pro 1.0.6"
  echo "程序目录: $DIR"
  echo "系统: $(uname -srm)"
  echo "glibc: $(getconf GNU_LIBC_VERSION 2>/dev/null || echo 未知)"
  echo "显示: DISPLAY=${DISPLAY:-未设置} WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-未设置}"
  echo "应用日志: $CACHE_BASE/app.log"
  echo "启动日志: $CACHE_BASE/launch.log"
}

case "${1:-}" in
  --version|-v)
    echo "PeriodicTable 1.0.6 (自包含 Linux x64 版)"
    exit 0
    ;;
  --diag)
    banner
    echo "--- 环境诊断 ---"
    QT_QPA_PLATFORM=offscreen run_app --diag
    exit $?
    ;;
  --check)
    banner
    echo "--- 动态库检查 ---"
    MISSING="$(check_elf)"
    if [ -n "$MISSING" ]; then
      echo "缺少以下动态库："
      printf '%s\n' "$MISSING"
      echo "如目标系统过旧，可尝试安装对应系统包，或联系发布者。"
      exit 1
    fi
    echo "动态库检查通过。"
    echo "--- 无窗口渲染 + 字体自检 ---"
    # 日志是追加写的，先记下当前位置，检查只看"本次运行新增"的部分，
    # 避免上一次的历史失败让判断永远为假。
    LOG_BEFORE=0
    [ -f "$CACHE_BASE/app.log" ] && LOG_BEFORE=$(wc -c < "$CACHE_BASE/app.log" 2>/dev/null || echo 0)
    QT_QPA_PLATFORM=offscreen PT_LOG_LEVEL=1 run_app \
      --size 1280x720 --screenshot "$CACHE_BASE/self-check.png"
    rc=$?
    NEWLOG="$(tail -c +$((LOG_BEFORE + 1)) "$CACHE_BASE/app.log" 2>/dev/null || true)"
    if [ "$rc" -eq 0 ] && [ -s "$CACHE_BASE/self-check.png" ]; then
      echo "渲染检查通过: $CACHE_BASE/self-check.png"
      echo "--- 本次运行日志 ---"
      printf '%s\n' "$NEWLOG" | tail -n 30
      if printf '%s' "$NEWLOG" | grep -q '字体自检: 失败'; then
        echo "警告: 字体自检未通过，中文可能显示为方框。"
        exit 2
      fi
      if printf '%s' "$NEWLOG" | grep -q '字体自检: 部分缺失'; then
        echo "警告: 部分中文字形缺失，个别字符可能显示为方框。"
        exit 3
      fi
    else
      echo "渲染检查失败，退出码: $rc"
      echo "--- 本次运行日志 ---"
      printf '%s\n' "$NEWLOG" | tail -n 40
      [ -z "$NEWLOG" ] && echo "(无新增日志，程序可能在 Qt 初始化阶段就退出了)"
    fi
    exit "$rc"
    ;;
esac

# 无显示服务时给出明确指引，而不是让 Qt 抛 "could not connect to display"
if [ -z "${QT_QPA_PLATFORM:-}" ] && [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
  echo "未检测到图形显示服务（DISPLAY / WAYLAND_DISPLAY 均为空）。"
  echo "请在 UOS 图形桌面的终端中运行本程序；服务器/SSH 环境请用:"
  echo "    $0 --check      # 无窗口自检"
  echo "    $0 --diag       # 环境诊断"
  echo "应用日志: $CACHE_BASE/app.log"
  exit 1
fi
if [ -z "${QT_QPA_PLATFORM:-}" ]; then export QT_QPA_PLATFORM=xcb; fi

LOG="$CACHE_BASE/launch.log"
{
  echo "[$(date '+%F %T')] === 启动 === platform=$QT_QPA_PLATFORM display=${DISPLAY:-} wayland=${WAYLAND_DISPLAY:-}"
  echo "[$(date '+%F %T')] app.log=$PT_LOG_FILE args: $*"
  run_app "$@"
  rc=$?
  echo "[$(date '+%F %T')] === 退出 rc=$rc ==="
  exit $rc
} >>"$LOG" 2>&1 &
pid=$!
sleep 2
if ! kill -0 "$pid" 2>/dev/null; then
  wait "$pid"; rc=$?
  # rc==0 表示程序主动正常退出（如 --screenshot 渲染一帧后退），不算失败
  if [ "$rc" -ne 0 ]; then
    echo "程序启动失败（退出码 $rc）。诊断信息："
    echo "--- 启动日志 (launch.log) ---"
    tail -n 25 "$LOG" 2>/dev/null
    echo "--- 应用日志 (app.log) ---"
    tail -n 30 "$CACHE_BASE/app.log" 2>/dev/null || echo "(无应用日志)"
    echo "完整日志: $LOG  和  $CACHE_BASE/app.log"
    echo "无窗口自检: $0 --check"
  fi
  exit "$rc"
fi
wait "$pid"
