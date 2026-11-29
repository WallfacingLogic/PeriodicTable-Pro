#!/bin/bash
set -e
SRC=/opt/focal-root/tmp/pt-build-src
BUILD=/opt/focal-root/tmp/pt-build3
rm -rf "$BUILD"
mkdir -p "$BUILD"
cd "$BUILD"

FOCAL_GCC_LIB=/opt/focal-root/usr/lib/gcc/x86_64-linux-gnu/9
FOCAL_LIB_PATH=/opt/focal-root/lib/x86_64-linux-gnu:/opt/focal-root/usr/lib/x86_64-linux-gnu:$FOCAL_GCC_LIB

cat > /tmp/gcc9-wrap.sh <<EOF
#!/bin/bash
exec /opt/focal-root/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2 --library-path $FOCAL_LIB_PATH /opt/focal-root/usr/bin/gcc-9 "\$@"
EOF
cat > /tmp/gxx9-wrap.sh <<EOF
#!/bin/bash
exec /opt/focal-root/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2 --library-path $FOCAL_LIB_PATH /opt/focal-root/usr/bin/g++-9 "\$@"
EOF
chmod +x /tmp/gcc9-wrap.sh /tmp/gxx9-wrap.sh

# 先测试包装器能否编译简单程序
echo 'int main(){return 0;}' > /tmp/t.cpp
/tmp/gxx9-wrap.sh -o /tmp/t /tmp/t.cpp && echo "WRAP COMPILE OK" || echo "WRAP COMPILE FAIL"

export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
cmake "$SRC" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PREFIX_PATH=/opt/focal-root/opt/Qt/6.2.4/gcc_64 \
  -DCMAKE_C_COMPILER=/tmp/gcc9-wrap.sh \
  -DCMAKE_CXX_COMPILER=/tmp/gxx9-wrap.sh \
  2>&1 | tail -10
