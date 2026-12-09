#!/bin/bash
# 模拟"目标机没有任何字体"：把 fontconfig 的搜索目录限制成只有包内 fonts/
# 这是最恶劣的老系统场景（干净最小安装）
set -e
GL=/opt/glibc228/root
STAGE=/tmp/pt-228
PKG="$STAGE/pkg"
LD_SO="$GL/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2"
mkdir -p "$STAGE/nofont"
cat > "$STAGE/isofont.conf" <<EOF
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "fonts.dtd">
<fontconfig>
  <dir>$PKG/fonts</dir>
  <cachedir>$STAGE/fontcache</cachedir>
  <match target="pattern">
    <test qual="any" name="family"><string>sans-serif</string></test>
    <edit name="family" mode="prepend" binding="strong"><string>Noto Sans CJK SC</string></edit>
  </match>
</fontconfig>
EOF
export FONTCONFIG_FILE="$STAGE/isofont.conf"
export PT_LOG_FILE="$STAGE/nofont.log"
export HOME="$STAGE/nofont"
export QT_PLUGIN_PATH="$PKG/plugins"
export QT_QPA_PLATFORM=offscreen
export QT_QPA_FONTDIR="$PKG/fonts"
echo "=== 仅用包内字体（模拟目标机无字体）==="
"$LD_SO" --library-path "$GL/lib/x86_64-linux-gnu:$PKG/lib" \
  "$PKG/PeriodicTable" --size 1280x720 --screenshot "$STAGE/nofont.png" 2>&1 | tail -8
echo "rc=$?"
ls -lh "$STAGE/nofont.png" 2>/dev/null || echo "NO PNG"
echo "=== 字体相关日志 ==="
grep -E '字体|字形|字体族' "$STAGE/nofont.log" | tail -10
