#!/bin/bash
# 在 focal chroot 内用 gcc-9 + Qt 6.2.4 构建（root 运行）
set -e
R=/opt/focal-root
SRC="$R/tmp/pt-src"
BUILD="$R/tmp/pt-build"
rm -rf "$SRC" "$BUILD"
mkdir -p "$SRC" "$BUILD"
cp -r "/mnt/c/Projects/C++/元素周期表/src" "$SRC/"
cp -r "/mnt/c/Projects/C++/元素周期表/resources" "$SRC/"
cp "/mnt/c/Projects/C++/元素周期表/CMakeLists.txt" "$SRC/"
chroot "$R" /bin/bash -c '
set -e
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
export LD_LIBRARY_PATH=/opt/Qt/6.2.4/gcc_64/lib
cd /tmp/pt-build
cmake /tmp/pt-src -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PREFIX_PATH=/opt/Qt/6.2.4/gcc_64 \
  -DCMAKE_C_COMPILER=/usr/bin/gcc-9 -DCMAKE_CXX_COMPILER=/usr/bin/g++-9 > /tmp/cmake.log 2>&1 || { tail -30 /tmp/cmake.log; exit 1; }
make -j"$(nproc)" > /tmp/make.log 2>&1 || { tail -60 /tmp/make.log; exit 1; }
ls -lh /tmp/pt-build/PeriodicTable
echo "MAX_GLIBC: $(objdump -T /tmp/pt-build/PeriodicTable | grep -oE "GLIBC_[0-9]+\.[0-9]+" | sort -uV | tail -1)"
'
