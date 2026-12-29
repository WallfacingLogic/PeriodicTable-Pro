#!/bin/bash
# 最终验收：把 tar.gz 解到一个干净目录，用 glibc 2.28 跑 run.sh --check
# 这是用户拿到包后的真实操作路径（解压 → ./run.sh）
set -e
GL=/opt/glibc228/root
TAR="${1:-/mnt/c/Projects/C++/元素周期表/dist/PeriodicTable-1.0.6-linux-x64.tar.gz}"
W=/tmp/final-check
rm -rf "$W"; mkdir -p "$W"
tar -xzf "$TAR" -C "$W"
NAME=PeriodicTable-1.0.6-linux-x64
PKG="$W/$NAME"
LD_SO="$GL/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2"

# run.sh 用的是系统 bash（glibc 2.28 只影响 C++ 程序），
# 这里把程序本身替换成"用 glibc 2.28 起"的包装，等价测试
mv "$PKG/PeriodicTable" "$PKG/PeriodicTable.real"
cat > "$PKG/PeriodicTable" <<EOF
#!/bin/sh
exec "$LD_SO" --library-path "$GL/lib/x86_64-linux-gnu:\$(dirname \$0)/lib" "\$(dirname \$0)/PeriodicTable.real" "\$@"
EOF
chmod +x "$PKG/PeriodicTable"

export HOME="$W/home"; mkdir -p "$HOME"
echo "=== 解压后 ./run.sh --check（glibc 2.28 运行时）==="
"$PKG/run.sh" --check 2>&1 | tail -30
echo "check rc=$?"
