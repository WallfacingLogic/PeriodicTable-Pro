#!/bin/bash
# 探测 focal chroot 与 Qt 6.2.4 的就绪情况（在 Kali 侧以 root 运行）
set -u
echo "=== chroot os ==="
chroot /opt/focal-root /bin/bash -c 'head -3 /etc/os-release; echo; gcc-9 --version | head -1; cmake --version | head -1'
echo
echo "=== chroot Qt ==="
chroot /opt/focal-root /bin/bash -c 'ls /opt/Qt/6.2.4/gcc_64/lib/libQt6Core.so.6 && /opt/Qt/6.2.4/gcc_64/bin/qmake -query QT_VERSION 2>/dev/null | head -1'
echo
echo "=== Qt 6.2.4 max GLIBC symbols ==="
for f in /opt/focal-root/opt/Qt/6.2.4/gcc_64/lib/libQt6Core.so.6 \
         /opt/focal-root/opt/Qt/6.2.4/gcc_64/lib/libQt6Gui.so.6 \
         /opt/focal-root/opt/Qt/6.2.4/gcc_64/lib/libQt6Widgets.so.6; do
  echo -n "$(basename "$f"): "
  objdump -T "$f" 2>/dev/null | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -uV | tail -1
done
echo
echo "=== plugins/platforms ==="
ls /opt/focal-root/opt/Qt/6.2.4/gcc_64/plugins/platforms/ 2>&1 | head
