#!/bin/bash
# Linux 发布一条龙：focal chroot 内构建 + v1.0.5 全自包含打包 + 验证
# 在 WSL (Kali) 上以普通用户运行，内部用 unshare 用户命名空间 chroot，无需 sudo。
# 用法: ./packaging/scripts/release-linux.sh [v1.0.5]
set -euo pipefail
cd "$(dirname "$0")/../.."
VER="${1:-v1.0.5}"
SRC_LINUX="/mnt/c/Projects/C++/元素周期表"

echo "=== 1. 同步源码到 focal chroot ==="
rsync -a --delete "$SRC_LINUX/src/" /opt/focal-root/tmp/pt-build-src/src/
cp "$SRC_LINUX/CMakeLists.txt" /opt/focal-root/tmp/pt-build-src/
cp "$SRC_LINUX/resources/resources.qrc" /opt/focal-root/tmp/pt-build-src/resources/
cp -r "$SRC_LINUX/resources/"*.png "$SRC_LINUX/resources/"*.ico /opt/focal-root/tmp/pt-build-src/resources/ 2>/dev/null || true

echo "=== 2. chroot 内编译 (gcc-9, glibc 2.31) ==="
cp packaging/scripts/chroot-build.sh /opt/focal-root/tmp/
wsl -- bash -c 'unshare -r --mount --pid --fork bash -c "mkdir -p /tmp/focal-mnt && mount --bind /opt/focal-root /tmp/focal-mnt && chroot /tmp/focal-mnt /tmp/chroot-build.sh"'

echo "=== 3. chroot 内打包全自包含 ==="
cp packaging/scripts/chroot-package-v105-full.sh /opt/focal-root/tmp/
wsl -- bash -c 'unshare -r --mount --pid --fork bash -c "mkdir -p /tmp/focal-mnt && mount --bind /opt/focal-root /tmp/focal-mnt && chroot /tmp/focal-mnt /tmp/chroot-package-v105-full.sh '"$VER"'"'

echo "=== 4. 拷出产物 ==="
mkdir -p dist
cp /opt/focal-root/tmp/PeriodicTable-${VER#v}-linux-x64.tar.gz "dist/" 2>/dev/null || \
cp /opt/focal-root/tmp/*.tar.gz "dist/PeriodicTable-${VER}-linux-x64.tar.gz"

echo "=== 5. 验证 ==="
TESTDIR=$(mktemp -d)
tar -xzf "dist/PeriodicTable-${VER}-linux-x64.tar.gz" -C "$TESTDIR"
bash packaging/scripts/verify.sh "$TESTDIR"/*/
rm -rf "$TESTDIR"

echo "RELEASE DONE: dist/PeriodicTable-${VER}-linux-x64.tar.gz"
