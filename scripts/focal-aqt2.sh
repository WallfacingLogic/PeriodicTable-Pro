#!/usr/bin/env bash
set -e
ROOT=/opt/focal-root
chroot "$ROOT" bash -c '
python3 -m pip --version 2>&1 | head -2
python3 -m pip install aqtinstall 2>&1 | tail -10
echo "=== aqt help ==="
python3 -m aqt --version 2>&1 | head -3 || true
echo "=== list-qt raw ==="
python3 -m aqt list-qt linux desktop 2>&1 | head -20 || true
'
