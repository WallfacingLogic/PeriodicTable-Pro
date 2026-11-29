#!/usr/bin/env bash
# 验证字体子集覆盖所有元素中文名（含超重元素生僻字）
set -e
PKG=$(find /mnt/c/Projects/C++ -name 'PeriodicTable-1.0.2-linux-x64.tar.gz' | head -1)
W=/tmp/pt-font-check; rm -rf "$W"; mkdir -p "$W"
tar -xzf "$PKG" -C "$W"
FONT="$W/PeriodicTable-1.0.2-linux-x64/fonts/NotoSansSC-Regular.otf"
echo "FONT: $(ls -lh "$FONT" | awk '{print $5}')"
# 用 fontTools 列出 cmap 覆盖的码点，检查超重元素生僻字
python3 - <<'PY'
from fontTools.ttLib import TTFont
import glob
f=glob.glob('/tmp/pt-font-check/*/fonts/NotoSansSC-Regular.otf')[0]
font=TTFont(f)
cmap=set()
for t in font['cmap'].tables:
    cmap.update(t.cmap.keys())
# 超重元素中文名字符
superheavy="𬬻𬭊𬭳𬭛𬭶鿏𫟼𫓧镆鉝鿬鿫"
missing=[c for c in superheavy if ord(c) not in cmap]
print("检查超重元素字:", ''.join(superheavy))
print("缺失:", ''.join(missing) if missing else "无 —— 全部覆盖 OK")
print("cmap 总数:", len(cmap))
PY
