#!/usr/bin/env bash
# 在 focal chroot (glibc 2.31) 中用 Qt 6.2.4 编译 PeriodicTable
set -e
ROOT=/opt/focal-root
chroot "$ROOT" bash -c '
set -e
export PATH=/opt/Qt/6.2.4/gcc_64/bin:$PATH
export LD_LIBRARY_PATH=/opt/Qt/6.2.4/gcc_64/lib:$LD_LIBRARY_PATH
rm -rf /tmp/pt-src /tmp/pt-build
mkdir -p /tmp/pt-src
# 只复制源码文件，排除 build/dist 等
SRC="/mnt/c/Projects/C++/元素周期表"
cp "$SRC"/*.cpp "$SRC"/*.h "$SRC"/CMakeLists.txt "$SRC"/resources.qrc /tmp/pt-src/
mkdir -p /tmp/pt-src/resources
cp "$SRC"/resources/* /tmp/pt-src/resources/
echo "=== files ==="
ls /tmp/pt-src | head -20
echo "=== cmake configure ==="
cmake -S /tmp/pt-src -B /tmp/pt-build -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PREFIX_PATH=/opt/Qt/6.2.4/gcc_64 2>&1 | tail -20
echo "=== build ==="
cmake --build /tmp/pt-build -j2 2>&1 | tail -40
echo "=== result ==="
ls -lh /tmp/pt-build/PeriodicTable 2>/dev/null || echo "BUILD FAILED"
'
