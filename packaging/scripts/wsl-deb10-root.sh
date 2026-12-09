#!/bin/bash
# 用 debootstrap 建一个 Debian 10 (glibc 2.28) 根，复刻老 UOS 的运行时，
# 在里面跑打包产物。这是最接近用户环境的验证（UOS 20 基线 = glibc 2.28）。
set -e
ROOT=/opt/deb10-root
if [ ! -x "$ROOT/bin/bash" ]; then
  # 先卸载可能残留的挂载点，再清空
  for d in proc sys dev/pts dev; do
    mountpoint -q "$ROOT/$d" && umount -l "$ROOT/$d" || true
  done
  rm -rf "$ROOT" 2>/dev/null || true
  mkdir -p "$ROOT"
  # buster 已归档，走 archive.debian.org
  debootstrap --variant=minbase --no-check-gpg --arch=amd64 \
    --include=libc6,libstdc++6,libgcc1 \
    buster "$ROOT" http://archive.debian.org/debian 2>&1 | tail -6
fi
mkdir -p "$ROOT/proc" "$ROOT/sys" "$ROOT/dev" "$ROOT/dev/pts" "$ROOT/tmp/pkg"
mountpoint -q "$ROOT/proc" || mount -t proc proc "$ROOT/proc"
mountpoint -q "$ROOT/dev"  || mount --bind /dev "$ROOT/dev"
mountpoint -q "$ROOT/dev/pts" || mount --bind /dev/pts "$ROOT/dev/pts"
echo "=== 目标根 glibc ==="
chroot "$ROOT" /bin/bash -c 'ldd --version | head -1; cat /etc/debian_version'
