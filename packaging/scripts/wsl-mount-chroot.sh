#!/bin/bash
# 挂载 focal chroot 伪文件系统（root）
set -e
R=/opt/focal-root
mkdir -p "$R/proc" "$R/sys" "$R/dev" "$R/dev/pts" "$R/tmp"
mountpoint -q "$R/proc"    || mount -t proc proc "$R/proc"
mountpoint -q "$R/sys"     || mount --bind /sys "$R/sys"
mountpoint -q "$R/dev"     || mount --bind /dev "$R/dev"
mountpoint -q "$R/dev/pts" || mount --bind /dev/pts "$R/dev/pts"
chroot "$R" /bin/bash -c 'echo CHROOT_OK; ldd --version | head -1; gcc-9 --version | head -1; nproc'
