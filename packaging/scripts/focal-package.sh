#!/usr/bin/env bash
# 在 focal chroot 内组装兼容老系统(glibc>=2.28)的自包含便携包
set -e
chroot /opt/focal-root bash -c '
set -e
export PATH=/opt/Qt/6.2.4/gcc_64/bin:$PATH
export LD_LIBRARY_PATH=/opt/Qt/6.2.4/gcc_64/lib:$LD_LIBRARY_PATH
SRC="/mnt/c/Projects/C++/元素周期表"
VER="1.0.2"
NAME="PeriodicTable-${VER}-linux-x64"
WORK=/tmp/pt-package
rm -rf "$WORK"; mkdir -p "$WORK/$NAME"
PKG="$WORK/$NAME"
BIN=/tmp/pt-build/PeriodicTable

echo "=== copy binary ==="
cp "$BIN" "$PKG/PeriodicTable"

echo "=== copy Qt libs ==="
mkdir -p "$PKG/lib"
cp -a /opt/Qt/6.2.4/gcc_64/lib/libQt6*.so* "$PKG/lib/"
cp -a /opt/Qt/6.2.4/gcc_64/lib/libicu*.so* "$PKG/lib/"

echo "=== copy Qt plugins ==="
mkdir -p "$PKG/plugins"
cp -a /opt/Qt/6.2.4/gcc_64/plugins/platforms "$PKG/plugins/"
cp -a /opt/Qt/6.2.4/gcc_64/plugins/imageformats "$PKG/plugins/"
cp -a /opt/Qt/6.2.4/gcc_64/plugins/xcbglintegrations "$PKG/plugins/" 2>/dev/null || true

echo "=== recursively collect non-glibc deps ==="
DEPLIST=/tmp/pt-deplist.txt
collect() {
  local target="$1"
  ldd "$target" 2>/dev/null | awk "/=> \// {print \$3}" > "$DEPLIST"
  while IFS= read -r lib; do
    [ -f "$lib" ] || continue
    local b=$(basename "$lib")
    case "$b" in
      libc.so.6|libm.so.6|libpthread.so.0|libdl.so.2|librt.so.1|libstdc++.so.6|libgcc_s.so.1|ld-linux*|libresolv.so.2) continue ;;
      # 系统基础库由目标系统提供(统信UOS均自带且更兼容)，不捆绑以免引入更高glibc要求
      libpng*|libsystemd*|libglib*|libgobject*|libgthread*|libgmodule*|libz.so*|libexpat*|libfreetype*|libfontconfig*|libX11*|libxcb*|libXau*|libXdmcp*|libICE*|libSM*|libuuid*|libdbus*|libGL*|libEGL*|libxkbcommon*|libicu*|libbrotli*|libzstd*|liblzma*|libgssapi*|libkrb5*|libk5crypto*|libcom_err*|libgcrypt*|libgpg-error*|libpcre*) continue ;;
    esac
    if [ ! -e "$PKG/lib/$b" ]; then
      cp -L "$lib" "$PKG/lib/$b"
      collect "$PKG/lib/$b"
    fi
  done < "$DEPLIST"
}
collect "$PKG/PeriodicTable"
for plug in "$PKG"/plugins/platforms/*.so "$PKG"/plugins/imageformats/*.so "$PKG"/plugins/xcbglintegrations/*.so; do
  [ -f "$plug" ] && collect "$plug"
done

echo "=== copy resources ==="
cp "$SRC/resources/PeriodicTable.png" "$PKG/periodic-table.png" 2>/dev/null || true
cp "$SRC/linux/periodic-table.desktop" "$PKG/" 2>/dev/null || true
cp "$SRC/linux/run-selfcontained.sh" "$PKG/run.sh"
# 用户级安装/卸载脚本（无需 root）
cp "$SRC/linux/install-user.sh" "$PKG/" 2>/dev/null || true
cp "$SRC/linux/uninstall-user.sh" "$PKG/" 2>/dev/null || true
cp "$SRC/linux/PORTABLE-README.md" "$PKG/README.md" 2>/dev/null || true

echo "=== generate font subset ==="
mkdir -p "$PKG/fonts"
python3 "$SRC/scripts/make-font-subset.py" "$PKG" "$SRC"

echo "=== chmod ==="
chmod +x "$PKG/PeriodicTable" "$PKG"/*.sh

echo "=== package ==="
cd "$WORK"
tar -czf "$NAME.tar.gz" "$NAME"
cp "$NAME.tar.gz" "$SRC/dist/"
echo "=== DONE: $NAME.tar.gz ==="
ls -lh "$NAME.tar.gz"
'
