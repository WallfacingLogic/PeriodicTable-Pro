#!/bin/bash
# 用新构建的二进制重新打包 v1.0.4-linux（带日志功能）
set -euo pipefail
VER="1.0.4"
SRC=/mnt/c/Projects/C++/元素周期表
ROOT=/opt/focal-root
QTLIB="$ROOT/opt/Qt/6.2.4/gcc_64/lib"
QTPLG="$ROOT/opt/Qt/6.2.4/gcc_64/plugins"
SYSLIB="$ROOT/usr/lib/x86_64-linux-gnu"
BIN="$ROOT/tmp/pt-build2/PeriodicTable"
WORK=/tmp/pt-uos-pkg
NAME="PeriodicTable-${VER}-linux-x64"
PKG="$WORK/$NAME"

rm -rf "$WORK"; mkdir -p "$PKG/lib" "$PKG/plugins/platforms" "$PKG/fonts"
cp "$BIN" "$PKG/PeriodicTable"

echo "=== Qt libraries ==="
qt_lib() {
  local base="$1" soname="$2"
  local real
  real=$(readlink -f "$QTLIB/$base$soname")
  cp -L "$real" "$PKG/lib/$(basename "$real")"
  ln -sf "$(basename "$real")" "$PKG/lib/$base$soname"
}
for m in Core Gui Widgets XcbQpa DBus OpenGL; do qt_lib "libQt6$m" ".so.6"; done
for m in icui18n icuuc icudata; do qt_lib "lib$m" ".so.56"; done

echo "=== focal system libraries ==="
sys_lib() {
  local f="$SYSLIB/$1"
  [ -e "$f" ] || { echo "MISSING $f"; exit 1; }
  local real; real=$(readlink -f "$f")
  cp -L "$real" "$PKG/lib/$(basename "$real")"
  ln -sf "$(basename "$real")" "$PKG/lib/$1"
}
for n in \
  libstdc++.so.6 libgcc_s.so.1 \
  libX11.so.6 libX11-xcb.so.1 libXau.so.6 libXdmcp.so.6 \
  libxcb.so.1 libxcb-icccm.so.4 libxcb-image.so.0 libxcb-keysyms.so.1 \
  libxcb-randr.so.0 libxcb-render-util.so.0 libxcb-render.so.0 \
  libxcb-shape.so.0 libxcb-shm.so.0 libxcb-sync.so.1 libxcb-xfixes.so.0 \
  libxcb-xkb.so.1 libxcb-util.so.1 \
  libxkbcommon.so.0 libxkbcommon-x11.so.0 \
  libGL.so.1 libGLX.so.0 libOpenGL.so.0 libGLdispatch.so.0 ; do
  sys_lib "$n"
done

echo "=== plugins ==="
for p in libqxcb.so libqoffscreen.so libqminimal.so; do
  cp "$QTPLG/platforms/$p" "$PKG/plugins/platforms/"
done

echo "=== resources / scripts / fonts ==="
cp "$SRC/resources/PeriodicTable.png" "$PKG/periodic-table.png"
cp "$SRC/linux/periodic-table.desktop" "$PKG/"
cp "$SRC/linux/run-selfcontained.sh" "$PKG/run.sh"
cp "$SRC/linux/install-user.sh" "$PKG/"
cp "$SRC/linux/uninstall-user.sh" "$PKG/"
cp "$SRC/linux/PORTABLE-README.md" "$PKG/README.md" 2>/dev/null || true
OLD=/tmp/pt-uos-audit/PeriodicTable-1.0.2-linux-x64/fonts
if [ -d "$OLD" ]; then
  cp "$OLD/NotoSansSC-Regular.otf" "$OLD/NotoSansSC-Bold.otf" "$PKG/fonts/"
else
  # fallback: 从旧包解压
  mkdir -p /tmp/pt-old-fonts && cd /tmp/pt-old-fonts
  tar -xzf "$SRC/dist/PeriodicTable-1.0.3-linux-x64.tar.gz" --wildcards '*/fonts/*' 2>/dev/null || true
  find . -name 'NotoSansSC-*.otf' -exec cp {} "$PKG/fonts/" \;
fi
chmod +x "$PKG/PeriodicTable" "$PKG"/*.sh

echo "=== verify GLIBC <= 2.28 ==="
fail=0
for f in "$PKG/PeriodicTable" "$PKG"/lib/* "$PKG"/plugins/platforms/*.so; do
  [ -f "$f" ] || continue
  v=$(objdump -T "$f" 2>/dev/null | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -V | tail -1 || true)
  [ -z "$v" ] && continue
  case "$v" in
    GLIBC_2.29|GLIBC_2.3[0-9]|GLIBC_2.[4-9][0-9]) echo "TOO NEW: $f $v"; fail=1;;
  esac
done
[ "$fail" -eq 0 ] || { echo "GLIBC CHECK FAILED"; exit 1; }

echo "=== verify no missing deps ==="
missing=0
for f in "$PKG/PeriodicTable" "$PKG"/lib/*.so* "$PKG"/plugins/platforms/*.so; do
  [ -f "$f" ] || continue
  out=$(LD_LIBRARY_PATH="$PKG/lib" ldd "$f" 2>/dev/null | grep 'not found' || true)
  [ -n "$out" ] && { echo "$f:"; echo "$out"; missing=1; }
done
[ "$missing" -eq 0 ] || { echo "DEPENDENCY CHECK FAILED"; exit 1; }
echo "ALL DEPENDENCIES RESOLVED"

echo "=== package ==="
mkdir -p "$SRC/dist"
cd "$WORK"
tar -czf "$SRC/dist/$NAME.tar.gz" "$NAME"
ls -lh "$SRC/dist/$NAME.tar.gz"
echo "DONE $NAME"
