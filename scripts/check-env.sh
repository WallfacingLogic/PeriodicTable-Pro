#!/usr/bin/env bash
echo "=== OS ==="
. /etc/os-release && echo "PRETTY_NAME=$PRETTY_NAME"
echo "=== glibc ==="
ldd --version | head -1
echo "=== gcc ==="
gcc --version 2>/dev/null | head -1 || echo "no gcc"
echo "=== cmake ==="
cmake --version 2>/dev/null | head -1 || echo "no cmake"
echo "=== Qt6 ==="
(qmake6 --version 2>/dev/null || qmake --version 2>/dev/null) | tail -2 || echo "no qmake"
echo "=== Qt6 cmake dirs ==="
find /usr -type d -name 'Qt6Config.cmake' 2>/dev/null | head -5
echo "=== docker ==="
command -v docker || echo "no docker"
echo "=== arch ==="
uname -m
