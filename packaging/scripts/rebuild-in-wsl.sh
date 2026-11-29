#!/bin/bash
set -e
SRC=/opt/focal-root/tmp/pt-build-src
BUILD=/opt/focal-root/tmp/pt-build3
rm -rf "$BUILD"
mkdir -p "$BUILD"
cd "$BUILD"

# focal 的 lib 路径
FL=/opt/focal-root/lib/x86_64-linux-gnu
FU=/opt/focal-root/usr/lib/x86_64-linux-gnu
FG=/opt/focal-root/usr/lib/gcc/x86_64-linux-gnu/9
LD=$FL/ld-linux-x86-64.so.2
FOCAL_LDP=$FL:$FU:$FG

# 包装器内部用 focal ld + LD_LIBRARY_PATH 启动 focal gcc；外部不污染环境
cat > /tmp/gcc9-wrap.sh <<EOF
#!/bin/bash
exec env LD_LIBRARY_PATH=$FOCAL_LDP $LD /opt/focal-root/usr/bin/gcc-9 "\$@"
EOF
cat > /tmp/gxx9-wrap.sh <<EOF
#!/bin/bash
exec env LD_LIBRARY_PATH=$FOCAL_LDP $LD /opt/focal-root/usr/bin/g++-9 "\$@"
EOF
chmod +x /tmp/gcc9-wrap.sh /tmp/gxx9-wrap.sh

echo 'int main(){return 0;}' > /tmp/t.cpp
if /tmp/gxx9-wrap.sh -o /tmp/t /tmp/t.cpp 2>/tmp/wrap-err.txt; then
  echo "WRAP COMPILE OK"
  echo "test binary max GLIBC: $(objdump -T /tmp/t | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -V | tail -1)"
else
  echo "WRAP COMPILE FAIL:"; /usr/bin/cat /tmp/wrap-err.txt; exit 1
fi

# 宿主机环境跑 cmake/make
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
unset LD_LIBRARY_PATH
cmake "$SRC" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PREFIX_PATH=/opt/focal-root/opt/Qt/6.2.4/gcc_64 \
  -DCMAKE_C_COMPILER=/tmp/gcc9-wrap.sh \
  -DCMAKE_CXX_COMPILER=/tmp/gxx9-wrap.sh \
  2>&1 | tail -8
echo "=== build ==="
make -j"$(nproc)" 2>&1 | tail -15
echo "=== binary ==="
ls -lh "$BUILD/PeriodicTable"
echo "max GLIBC: $(objdump -T "$BUILD/PeriodicTable" 2>/dev/null | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -V | tail -1)"
