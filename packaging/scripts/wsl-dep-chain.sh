#!/bin/bash
# 查询依赖链：谁 NEEDED libsystemd / libgcrypt / libgpg-error
set -e
PKG=/opt/focal-root/tmp/out/PeriodicTable-1.0.6-linux-x64
echo "=== 包内谁 NEEDED libsystemd.so.0 ==="
for f in "$PKG"/lib/*.so* "$PKG"/plugins/*/*.so "$PKG/PeriodicTable"; do
  [ -f "$f" ] || continue
  objdump -p "$f" 2>/dev/null | grep -q 'NEEDED.*libsystemd\.so\.0' && echo "  $(basename "$f")"
done
echo "=== 包内谁 NEEDED libgcrypt / libgpg-error ==="
for f in "$PKG"/lib/*.so* "$PKG"/plugins/*/*.so; do
  [ -f "$f" ] || continue
  objdump -p "$f" 2>/dev/null | grep -qE 'NEEDED.*lib(gcrypt|gpg-error)' && echo "  $(basename "$f")"
done
echo "=== libsystemd 自身 NEEDED ==="
objdump -p "$PKG/lib/libsystemd.so.0" 2>/dev/null | grep NEEDED
echo "=== libblkid / libmount / libselinux NEEDED ==="
for n in libblkid.so.1 libmount.so.1 libselinux.so.1; do
  echo "-- $n"
  objdump -p "$PKG/lib/$n" 2>/dev/null | grep NEEDED
done
