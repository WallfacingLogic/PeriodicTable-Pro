#!/usr/bin/env bash
set -e
chroot /opt/focal-root bash -c '
echo "=== binary GLIBC requirement ==="
objdump -T /tmp/pt-build/PeriodicTable | grep -oE "GLIBC_[0-9]+\.[0-9]+" | sort -uV | tail -5
echo "=== Qt requirement ==="
objdump -T /tmp/pt-build/PeriodicTable | grep -oE "Qt6_[A-Za-z]+_[0-9]+" | sort -uV | head -20
echo "=== ldd (with Qt path) ==="
export LD_LIBRARY_PATH=/opt/Qt/6.2.4/gcc_64/lib
ldd /tmp/pt-build/PeriodicTable | head -30
'
