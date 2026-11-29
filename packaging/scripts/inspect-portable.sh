#!/usr/bin/env bash
PKG=$(find /mnt/c/Projects/C++ -name 'PeriodicTable-1.0.2-linux-x64.tar.gz' | head -1)
echo "PKG=$PKG"
rm -rf /tmp/pt-inspect; mkdir -p /tmp/pt-inspect
tar -xzf "$PKG" -C /tmp/pt-inspect
D=/tmp/pt-inspect/PeriodicTable-1.0.2-linux-x64
find "$D" -maxdepth 2 -type d | sort
echo "=== run.sh ==="
cat "$D/run.sh"
