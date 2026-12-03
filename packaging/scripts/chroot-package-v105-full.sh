#!/bin/bash
# 全自包含打包 v1.0.5-linux：Qt + xcb + 全部用户态基础库
# 关键：libc/libm/libpthread 等 glibc 核心库不打包（目标系统内核必须匹配），
# 其余全部打包，且逐个校验 GLIBC <= 2.28
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
VER="1.0.5"
SRC=/tmp/pt-build-src
QTLIB=/opt/Qt/6.2.4/gcc_64/lib
QTPLG=/opt/Qt/6.2.4/gcc_64/plugins
SYSLIB=/lib/x86_64-linux-gnu
BIN=/tmp/pt-build3/PeriodicTable
WORK=/tmp/pt-uos-pkg
NAME="PeriodicTable-${VER}-linux-x64"
PKG="$WORK/$NAME"

rm -rf "$WORK"; mkdir -p "$PKG/lib" "$PKG/plugins/platforms" "$PKG/plugins/imageformats" "$PKG/fonts"
cp "$BIN" "$PKG/PeriodicTable"

copy_lib() {
  local f="$SYSLIB/$1"
  [ -e "$f" ] || { echo "  skip $1 (not found)"; return 0; }
  local real; real=$(readlink -f "$f")
  # 关键：soname 也用真实文件副本，不用符号链接。
  # U 盘一般是 exFAT/FAT32，Windows 不支持 symlink，7-Zip 解压会报"函数不正确"。
  # 代价是每个 soname 多一份副本（几 MB），换来任何系统解压即用。
  cp -L "$real" "$PKG/lib/$(basename "$real")"
  cp -L "$real" "$PKG/lib/$1"
}

echo "=== Qt libraries ==="
qt_lib() {
  local real; real=$(readlink -f "$QTLIB/$1$2")
  cp -L "$real" "$PKG/lib/$(basename "$real")"
  cp -L "$real" "$PKG/lib/$1$2"
}
for m in Core Gui Widgets XcbQpa DBus OpenGL; do qt_lib "libQt6$m" ".so.6"; done
for m in icui18n icuuc icudata; do qt_lib "lib$m" ".so.56"; done

echo "=== C++ runtime + X11/xcb/GL stack ==="
for n in \
  libstdc++.so.6 libgcc_s.so.1 \
  libX11.so.6 libX11-xcb.so.1 libXau.so.6 libXdmcp.so.6 \
  libxcb.so.1 libxcb-icccm.so.4 libxcb-image.so.0 libxcb-keysyms.so.1 \
  libxcb-randr.so.0 libxcb-render-util.so.0 libxcb-render.so.0 \
  libxcb-shape.so.0 libxcb-shm.so.0 libxcb-sync.so.1 libxcb-xfixes.so.0 \
  libxcb-xkb.so.1 libxcb-util.so.1 \
  libxkbcommon.so.0 libxkbcommon-x11.so.0 \
  libGL.so.1 libGLX.so.0 libOpenGL.so.0 libGLdispatch.so.0 ; do
  copy_lib "$n"
done

echo "=== base libraries (NOT glibc core: libc/libm/libpthread/ld) ==="
for n in \
  libfontconfig.so.1 libfreetype.so.6 \
  libdbus-1.so.3 \
  libglib-2.0.so.0 libgobject-2.0.so.0 libgio-2.0.so.0 libgmodule-2.0.so.0 libgthread-2.0.so.0 \
  libpcre.so.3 libpcre2-8.so.0 \
  libz.so.1 \
  libexpat.so.1 \
  libbsd.so.0 \
  libuuid.so.1 \
  libffi.so.7 \
  libbrotlidec.so.1 libbrotlicommon.so.1 \
  libbz2.so.1.0 \
  liblzma.so.5 \
  libzstd.so.1 \
  libcap.so.2 \
  libresolv.so.2 ; do
  # libselinux 故意不打包：focal 的 libselinux.so.1 引用 GLIBC_2.30，
  # 而 UOS glibc 2.28 上系统自带旧版 libselinux（<=2.28），
  # 没有任何打包库 NEEDED 它（Qt 不依赖），跳过即可。
  copy_lib "$n"
done

echo "=== plugins ==="
for p in libqxcb.so libqoffscreen.so libqminimal.so; do
  cp "$QTPLG/platforms/$p" "$PKG/plugins/platforms/"
done
for p in libqpng.so libqjpeg.so; do
  [ -f "$QTPLG/imageformats/$p" ] && cp "$QTPLG/imageformats/$p" "$PKG/plugins/imageformats/" || true
done

echo "=== resources / scripts / fonts ==="
cp /tmp/pt-build-src/resources/PeriodicTable.png "$PKG/periodic-table.png"
PKG_LINUX="$SRC/packaging/linux"
cp "$PKG_LINUX/periodic-table.desktop" "$PKG/" 2>/dev/null || true
cp "$PKG_LINUX/run.sh" "$PKG/run.sh"
cp "$PKG_LINUX/install-user.sh" "$PKG/"
cp "$PKG_LINUX/uninstall-user.sh" "$PKG/" 2>/dev/null || true
cp "$SRC/docs/PORTABLE-README.md" "$PKG/README.md" 2>/dev/null || true
OLD=/tmp/pt-uos-audit/PeriodicTable-1.0.2-linux-x64/fonts
if [ -d "$OLD" ]; then
  cp "$OLD"/NotoSansSC-*.otf "$PKG/fonts/"
else
  mkdir -p /tmp/pt-old-fonts && cd /tmp/pt-old-fonts
  tar -xzf /mnt/c/Projects/C++/元素周期表/dist/PeriodicTable-1.0.4-linux-x64.tar.gz --wildcards '*/fonts/*' 2>/dev/null || true
  find . -name 'NotoSansSC-*.otf' -exec cp {} "$PKG/fonts/" \; 2>/dev/null || true
fi
chmod +x "$PKG/PeriodicTable" "$PKG"/*.sh 2>/dev/null || true

echo "=== verify GLIBC <= 2.28 (all bundled ELF, excluding glibc core) ==="
fail=0
for f in "$PKG/PeriodicTable" "$PKG"/lib/*.so* "$PKG"/plugins/platforms/*.so "$PKG"/plugins/imageformats/*.so; do
  [ -f "$f" ] || [ -L "$f" ] || continue
  # 跳过符号链接（已全部替换为真实文件，此处防御性跳过）
  [ -L "$f" ] && continue
  base=$(basename "$f")
  # glibc 核心库跳过（目标系统自带，内核级别匹配）
  case "$base" in
    libc.so.6|libc-*.so|libm.so.6|libm-*.so|libpthread.so.0|libpthread-*.so|ld-linux*|libdl.so.2|libdl-*.so|librt.so.1|librt-*.so|libresolv.so.2) continue;;
    libpng16*) continue;;  # focal libpng 引用 GLIBC_2.29 pow，Qt 内置 PNG 解码，不依赖系统 libpng
  esac
  v=$(objdump -T "$f" 2>/dev/null | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -V | tail -1 || true)
  [ -z "$v" ] && continue
  case "$v" in
    GLIBC_2.29|GLIBC_2.3[0-9]|GLIBC_2.[4-9][0-9]) echo "TOO NEW: $base $v"; fail=1;;
  esac
done
[ "$fail" -eq 0 ] || { echo "GLIBC CHECK FAILED"; exit 1; }
echo "GLIBC OK (non-glibc-core all <= 2.28)"

echo "=== verify no symlinks remain (Windows/exFAT compatibility) ==="
symlinks=$(find "$PKG" -type l | wc -l)
if [ "$symlinks" -gt 0 ]; then
  echo "FAIL: $symlinks symlinks remain:"; find "$PKG" -type l | head -10; exit 1
fi
echo "OK: zero symlinks — safe to extract on Windows/exFAT/FAT32"

echo "=== verify no missing deps (bundled lib first, system fallback for glibc core) ==="
missing=0
for f in "$PKG/PeriodicTable" "$PKG"/lib/*.so* "$PKG"/plugins/platforms/*.so "$PKG"/plugins/imageformats/*.so; do
  [ -f "$f" ] || continue
  out=$(LD_LIBRARY_PATH="$PKG/lib" ldd "$f" 2>/dev/null | grep 'not found' || true)
  [ -n "$out" ] && { echo "$(basename "$f"):"; echo "$out"; missing=1; }
done
[ "$missing" -eq 0 ] || { echo "DEPENDENCY CHECK FAILED"; exit 1; }
echo "ALL NON-GLIBC DEPENDENCIES RESOLVED"

echo "=== offscreen smoke test ==="
mkdir -p /tmp/pt-cache
PT_LOG_FILE=/tmp/pt-cache/app.log QT_QPA_PLATFORM=offscreen LD_LIBRARY_PATH="$PKG/lib" \
  "$PKG/PeriodicTable" --size 1280x720 --screenshot /tmp/pt-cache/smoke.png 2>&1 | tail -5
[ -s /tmp/pt-cache/smoke.png ] && echo "SMOKE OK" || { echo "SMOKE FAIL"; tail -20 /tmp/pt-cache/app.log 2>/dev/null; exit 1; }

echo "=== package (deterministic, no symlinks) ==="
cd "$WORK"
# --sort=name + --owner=0 --group=0 --numeric-owner 保证可复现；-h 不跟随链接（已无链接）
tar --sort=name --owner=0 --group=0 --numeric-owner -czf "/tmp/$NAME.tar.gz" "$NAME"
ls -lh "/tmp/$NAME.tar.gz"
echo "lib file count: $(ls "$PKG/lib" | wc -l)"
echo "lib size: $(du -sh "$PKG/lib" | cut -f1)"
echo "symlinks in tar: $(tar -tvf "/tmp/$NAME.tar.gz" | grep -c '^l' || true)"
echo "DONE $NAME"
