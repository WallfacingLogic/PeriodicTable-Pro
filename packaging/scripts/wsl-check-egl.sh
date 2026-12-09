#!/bin/bash
# 检查 focal 里 libEGL / libGLESv2 的 GLIBC 需求，决定能否直接打包
set -e
R=/opt/focal-root
chroot "$R" /bin/bash -c '
for n in libEGL.so.1 libGLESv2.so.2 libGL.so.1 libGLX.so.0 libOpenGL.so.0 libGLdispatch.so.0; do
  f=/lib/x86_64-linux-gnu/$n
  [ -e "$f" ] || f=/usr/lib/x86_64-linux-gnu/$n
  if [ -e "$f" ]; then
    real=$(readlink -f "$f")
    v=$(objdump -T "$real" | grep -oE "GLIBC_[0-9]+\.[0-9]+" | sort -uV | tail -1)
    printf "  %-22s %-28s %s\n" "$n" "$(basename $real)" "${v:-无}"
  else
    printf "  %-22s 不存在\n" "$n"
  fi
done'
