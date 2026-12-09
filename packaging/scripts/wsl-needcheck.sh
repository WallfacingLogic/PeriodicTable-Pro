#!/bin/bash
# 打印 Qt 6.2.4 关键库与插件的 NEEDED 清单（root）
R=/opt/focal-root
chroot "$R" /bin/bash -c '
for f in /opt/Qt/6.2.4/gcc_64/lib/libQt6XcbQpa.so.6 /opt/Qt/6.2.4/gcc_64/plugins/platforms/libqxcb.so; do
  echo "== $f"
  objdump -p "$f" | grep NEEDED
done
echo
echo "== libpng16 max GLIBC"
objdump -T /lib/x86_64-linux-gnu/libpng16.so.16 | grep -oE "GLIBC_[0-9]+\.[0-9]+" | sort -uV | tail -1
'
