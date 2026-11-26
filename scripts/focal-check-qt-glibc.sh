#!/usr/bin/env bash
set -e
chroot /opt/focal-root bash -c '
echo "=== Qt6.2.4 libs max GLIBC ==="
for f in /opt/Qt/6.2.4/gcc_64/lib/libQt6Core.so.6 /opt/Qt/6.2.4/gcc_64/lib/libQt6Gui.so.6 /opt/Qt/6.2.4/gcc_64/lib/libQt6Widgets.so.6 /opt/Qt/6.2.4/gcc_64/plugins/platforms/libqxcb.so; do
  m=$(objdump -T "$f" 2>/dev/null | grep -oE "GLIBC_[0-9]+\.[0-9]+" | sort -V | tail -1)
  echo "$(basename $f): $m"
done
'
