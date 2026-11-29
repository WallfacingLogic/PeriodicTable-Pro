#!/usr/bin/env bash
set -e
PKG=$(find /mnt/c/Projects/C++ -name 'PeriodicTable-1.0.2-linux-x64.tar.gz' | head -1)
W=/tmp/pt-shot; rm -rf "$W"; mkdir -p "$W"
tar -xzf "$PKG" -C "$W"
cd "$W/PeriodicTable-1.0.2-linux-x64"
OUT="/mnt/c/Projects/C++/元素周期表/dist/linux-cleanroom-test.png"
QT_QPA_PLATFORM=offscreen ./run.sh --size 1280x720 --screenshot "$OUT" 2>&1 | tail -3 || true
ls -lh "$OUT"
