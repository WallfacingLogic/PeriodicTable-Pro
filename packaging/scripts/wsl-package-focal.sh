#!/bin/bash
# 组包：focal chroot 构建的二进制 + Qt 6.2.4 + 系统依赖 + 中文字体 + run.sh
# 目标：老 UOS（glibc 2.28）解压即用；无符号链接（U盘/exFAT 友好）
#
# 关键取舍：
#  - 少量库在 focal 里已要求 GLIBC_2.29+（libpng16、libsystemd、libmount…），
#    改用 Debian 10(buster, glibc 2.28) 构建的同名库，保证 <= 2.28。
#  - 不打包 glibc 核心库（libc/libm/libpthread/libdl/ld-linux）。
#  - libEGL 打包 focal 版（GLIBC_2.14）；它只是 GLVND 分发层，
#    真正的驱动由目标机 /usr/lib 下的厂商库提供。
set -euo pipefail
R=/opt/focal-root
VER="1.0.6"
NAME="PeriodicTable-${VER}-linux-x64"
OUT="$R/tmp/out"
PKG="$OUT/$NAME"
QT=/opt/Qt/6.2.4/gcc_64
SYSLIB=/lib/x86_64-linux-gnu
# buster(glibc 2.28) 版库，用于替换 focal 里要求过高 glibc 的那些
BUSTER=/opt/deb10-libs/root

rm -rf "$OUT"
mkdir -p "$PKG"/{lib,plugins/platforms,plugins/imageformats,fonts}

chroot "$R" /bin/bash -c "
set -e
QT=$QT
SYSLIB=$SYSLIB
PKG=/tmp/out/$NAME
cp /tmp/pt-build/PeriodicTable \$PKG/PeriodicTable

copy_lib() {
  local f=\"\$SYSLIB/\$1\"
  [ -e \"\$f\" ] || { echo \"  skip \$1\"; return 0; }
  local real; real=\$(readlink -f \"\$f\")
  cp -L \"\$real\" \"\$PKG/lib/\$(basename \"\$real\")\"
  cp -L \"\$real\" \"\$PKG/lib/\$1\"
}
qt_lib() {
  local real; real=\$(readlink -f \"\$QT/lib/\$1\$2\")
  cp -L \"\$real\" \"\$PKG/lib/\$(basename \"\$real\")\"
  cp -L \"\$real\" \"\$PKG/lib/\$1\$2\"
}

echo '=== Qt 库 ==='
for m in Core Gui Widgets XcbQpa DBus OpenGL; do qt_lib \"libQt6\$m\" \".so.6\"; done
for m in icui18n icuuc icudata; do qt_lib \"lib\$m\" \".so.56\"; done

echo '=== C++ 运行时 + X11/xcb/GL ==='
for n in libstdc++.so.6 libgcc_s.so.1 \
  libX11.so.6 libX11-xcb.so.1 libXau.so.6 libXdmcp.so.6 \
  libxcb.so.1 libxcb-icccm.so.4 libxcb-image.so.0 libxcb-keysyms.so.1 \
  libxcb-randr.so.0 libxcb-render-util.so.0 libxcb-render.so.0 \
  libxcb-shape.so.0 libxcb-shm.so.0 libxcb-sync.so.1 libxcb-xfixes.so.0 \
  libxcb-xkb.so.1 libxcb-util.so.1 libxcb-glx.so.0 \
  libxkbcommon.so.0 libxkbcommon-x11.so.0 \
  libGL.so.1 libGLX.so.0 libOpenGL.so.0 libGLdispatch.so.0 \
  libEGL.so.1 libGLESv2.so.2; do copy_lib \$n; done

echo '=== 基础库 ==='
for n in libfontconfig.so.1 libfreetype.so.6 libdbus-1.so.3 \
  libglib-2.0.so.0 libgobject-2.0.so.0 libgio-2.0.so.0 libgmodule-2.0.so.0 libgthread-2.0.so.0 \
  libpcre.so.3 libpcre2-8.so.0 libz.so.1 libexpat.so.1 libbsd.so.0 libuuid.so.1 \
  libffi.so.7 libbrotlidec.so.1 libbrotlicommon.so.1 libbz2.so.1.0 liblzma.so.5 \
  libzstd.so.1 libcap.so.2 libresolv.so.2 libmd4c.so.0 libgraphite2.so.3; do copy_lib \$n; done
" 2>&1 | tail -12

echo "=== 补入 buster(glibc 2.28) 库 ==="
for n in libpng16.so.16 libselinux.so.1 libsystemd.so.0 libblkid.so.1 libmount.so.1 \
         libgcrypt.so.20 libgpg-error.so.0 liblz4.so.1; do
  # 精确匹配 SONAME 文件（libpng16.so.16.36.0 / libsystemd.so.0.25.0 等）
  src=""
  for cand in $(find "$BUSTER" -type f -name "$n*" 2>/dev/null || true); do
    src="$cand"; break
  done
  if [ -n "$src" ] && [ -f "$src" ]; then
    cp -L "$src" "$PKG/lib/$n"
    echo "  ✓ $n  <- $(basename "$src")"
  else
    echo "  ! 未找到 $n"
  fi
done

chroot "$R" /bin/bash -c "
set -e
QT=$QT
PKG=/tmp/out/$NAME
echo '=== 插件 ==='
for p in libqxcb.so libqoffscreen.so libqminimal.so; do
  cp \"\$QT/plugins/platforms/\$p\" \"\$PKG/plugins/platforms/\" 2>/dev/null || true
done
for p in libqjpeg.so libqpng.so libqgif.so libqico.so; do
  cp \"\$QT/plugins/imageformats/\$p\" \"\$PKG/plugins/imageformats/\" 2>/dev/null || true
done

echo '=== 中文字体 ==='
cp /usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc \"\$PKG/fonts/\" 2>/dev/null || true
cp /usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc \"\$PKG/fonts/\" 2>/dev/null || true
ls -1 \"\$PKG/fonts\"
" 2>&1 | tail -8

echo "=== 脚本与文档 ==="
cp "/mnt/c/Projects/C++/元素周期表/packaging/linux/run.sh" "$PKG/run.sh"
cp "/mnt/c/Projects/C++/元素周期表/packaging/linux/periodic-table.desktop" "$PKG/" 2>/dev/null || true
cp "/mnt/c/Projects/C++/元素周期表/packaging/linux/install-user.sh" "$PKG/" 2>/dev/null || true
cp "/mnt/c/Projects/C++/元素周期表/packaging/linux/uninstall-user.sh" "$PKG/" 2>/dev/null || true
cp "/mnt/c/Projects/C++/元素周期表/resources/PeriodicTable.png" "$PKG/periodic-table.png" 2>/dev/null || true
cp "/mnt/c/Projects/C++/元素周期表/LICENSE" "$PKG/" 2>/dev/null || true
sed -i 's/\r$//' "$PKG"/*.sh 2>/dev/null || true
chmod +x "$PKG/PeriodicTable" "$PKG"/*.sh 2>/dev/null || true

echo "=== 校验：GLIBC <= 2.28 ==="
fail=0
for f in "$PKG/PeriodicTable" "$PKG"/lib/*.so* "$PKG"/plugins/platforms/*.so "$PKG"/plugins/imageformats/*.so; do
  [ -f "$f" ] || continue
  base=$(basename "$f")
  case "$base" in
    libc.so.6|libm.so.6|libpthread.so.0|libdl.so.2|ld-linux*) continue;;
  esac
  v=$(objdump -T "$f" 2>/dev/null | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -uV | tail -1 || true)
  [ -z "$v" ] && continue
  case "$v" in
    GLIBC_2.29|GLIBC_2.3[0-9]|GLIBC_2.[4-9][0-9]) echo "TOO NEW: $base $v"; fail=1;;
  esac
done
[ "$fail" -eq 0 ] && echo "GLIBC OK" || { echo "GLIBC CHECK FAILED"; exit 1; }

echo "=== 校验：无符号链接 ==="
syms=$(find "$PKG" -type l | wc -l)
[ "$syms" -eq 0 ] && echo "OK 无符号链接" || { echo "FAIL 残留 $syms 个符号链接"; find "$PKG" -type l | head; exit 1; }

echo "=== 校验：依赖完整（中文提示，缺库即失败）==="
missing=0
for f in "$PKG/PeriodicTable" "$PKG"/lib/*.so* "$PKG"/plugins/platforms/*.so "$PKG"/plugins/imageformats/*.so; do
  [ -f "$f" ] || continue
  out=$(LD_LIBRARY_PATH="$PKG/lib:$PKG/plugins/platforms" ldd "$f" 2>/dev/null | grep 'not found' || true)
  [ -n "$out" ] && { echo "$(basename "$f"):"; echo "$out"; missing=1; }
done
[ "$missing" -eq 0 ] && echo "依赖全部解析" || { echo "DEPENDENCY CHECK FAILED"; exit 1; }

echo "=== 统计 ==="
du -sh "$PKG"; echo "库数量: $(ls "$PKG/lib" | wc -l)"
