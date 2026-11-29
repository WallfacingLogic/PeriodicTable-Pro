#!/usr/bin/env bash
set -e
chroot /opt/focal-root bash -c '
export DEBIAN_FRONTEND=noninteractive
apt-get install -y -qq fonts-noto-cjk python3-pip 2>&1 | tail -3
python3 -m pip install -q fonttools 2>&1 | tail -3
echo "=== Noto CJK fonts ==="
ls /usr/share/fonts/opentype/noto/ 2>/dev/null | head
echo DONE
'
