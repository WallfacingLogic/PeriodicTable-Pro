#!/bin/bash
# 在 focal chroot 内用 gcc-9 构建（glibc 2.31 兼容 UOS 2.28）
set -e
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
export LD_LIBRARY_PATH=/opt/Qt/6.2.4/gcc_64/lib
SRC=/tmp/pt-build-src
# 清理：把旧根目录散文件迁移进 src/ 后，删除根目录残留源码，
# 避免 CMake 把根目录的 main.cpp 等误认为源文件导致"undefined reference to main"
for f in main.cpp mainwindow.cpp mainwindow.h periodictablewidget.cpp periodictablewidget.h \
         elementdata.cpp elementdata.h elementdetailpanel.cpp elementdetailpanel.h \
         glassstyle.cpp glassstyle.h titlebar.cpp titlebar.h applog.cpp applog.h resources.qrc; do
  [ -f "$SRC/$f" ] && rm -f "$SRC/$f"
done
rm -f "$SRC/CMakeCache.txt"
rm -rf "$SRC/CMakeFiles" "$SRC/build-linux-fix"
BUILD=/tmp/pt-build3
rm -rf "$BUILD"
mkdir -p "$BUILD"
cd "$BUILD"
gcc-9 --version | head -1
cmake "$SRC" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PREFIX_PATH=/opt/Qt/6.2.4/gcc_64 \
  -DCMAKE_C_COMPILER=/usr/bin/gcc-9 \
  -DCMAKE_CXX_COMPILER=/usr/bin/g++-9 \
  2>&1 | tail -8
echo "=== build ==="
make -j"$(nproc)" 2>&1 | tail -15
echo "=== binary ==="
ls -lh "$BUILD/PeriodicTable"
echo "max GLIBC: $(objdump -T "$BUILD/PeriodicTable" | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -V | tail -1)"
