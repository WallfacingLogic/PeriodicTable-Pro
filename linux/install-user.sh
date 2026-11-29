#!/usr/bin/env bash
# 用户级安装；只写 HOME，不需要 root。
set -e
APPDIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
INSTALLDIR="$DATA_HOME/periodic-table"
BINDIR="$HOME/.local/bin"
DESKTOPDIR="$DATA_HOME/applications"
ICONDIR="$DATA_HOME/icons/hicolor/256x256/apps"
STAGE="$DATA_HOME/.periodic-table-install-$$"
cleanup() { rm -rf "$STAGE"; }
trap cleanup EXIT INT TERM

if [ "$(id -u)" -eq 0 ]; then
  echo "请使用普通用户运行；不要使用 sudo。程序只安装到当前用户目录。"
  exit 1
fi
[ -x "$APPDIR/PeriodicTable" ] || { echo "程序文件不存在: $APPDIR/PeriodicTable"; exit 1; }
[ -d "$APPDIR/lib" ] || { echo "运行库目录不存在: $APPDIR/lib"; exit 1; }
echo "==> 安装到 $INSTALLDIR（无需 root）"
mkdir -p "$DATA_HOME" "$BINDIR" "$DESKTOPDIR" "$ICONDIR"
mkdir -p "$STAGE"
cp -a "$APPDIR"/. "$STAGE/"
chmod +x "$STAGE/PeriodicTable" "$STAGE"/*.sh
rm -f "$STAGE/periodic-table-linux-selfcontained.tar.gz" "$STAGE"/*.tar.gz
# 原子替换，避免旧版残留与新包混用。
rm -rf "$INSTALLDIR.old"
[ ! -d "$INSTALLDIR" ] || mv "$INSTALLDIR" "$INSTALLDIR.old"
mv "$STAGE" "$INSTALLDIR"
rm -rf "$INSTALLDIR.old"

ln -sf "$INSTALLDIR/run.sh" "$BINDIR/PeriodicTable"
chmod +x "$BINDIR/PeriodicTable"
[ ! -f "$INSTALLDIR/periodic-table.png" ] || cp -f "$INSTALLDIR/periodic-table.png" "$ICONDIR/periodic-table.png"
cat > "$DESKTOPDIR/periodic-table.desktop" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=元素周期表
Comment=专业完整的交互式元素周期表
Exec=$INSTALLDIR/run.sh
Icon=periodic-table
Terminal=false
Categories=Education;Science;Chemistry;
Keywords=元素周期表;化学;periodic;table;chemistry;
StartupNotify=true
EOF
chmod +x "$DESKTOPDIR/periodic-table.desktop"
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$DESKTOPDIR" >/dev/null 2>&1 || true

echo "==> 安装完成。正在检查运行库与离屏渲染……"
if "$INSTALLDIR/run.sh" --check; then
  echo "==> 检查通过，可从开始菜单启动『元素周期表』。"
else
  echo "==> 检查未通过。请把上面的错误与以下日志发来："
  echo "    启动日志: $HOME/.cache/periodic-table/launch.log"
  echo "    应用日志: $HOME/.cache/periodic-table/app.log"
  exit 1
fi
echo "终端启动: $BINDIR/PeriodicTable"
