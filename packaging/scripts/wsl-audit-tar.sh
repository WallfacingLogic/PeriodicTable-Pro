#!/bin/bash
set -e
cd /tmp/verify-tar/PeriodicTable-1.0.6-linux-x64
echo "=== 行尾检查 ==="
for f in run.sh install-user.sh uninstall-user.sh periodic-table.desktop; do
  if [ -f "$f" ]; then
    if grep -q $'\r' "$f"; then
      echo "  CRLF  $f   <-- 有问题"
    else
      echo "  LF    $f"
    fi
  fi
done
echo "=== 权限位 ==="
ls -l run.sh PeriodicTable install-user.sh | awk '{print $1, $9}'
echo "=== 包内容概览 ==="
echo "  库数量: $(find lib -type f -name '*.so*' | wc -l)"
echo "  字体数量: $(find fonts -type f | wc -l)"
echo "  字体大小: $(du -sh fonts | cut -f1)"
echo "  总大小: $(du -sh . | cut -f1)"
echo "=== 最高 GLIBC 需求 ==="
for f in PeriodicTable $(find lib -type f -name '*.so*'); do
  objdump -T "$f" 2>/dev/null | grep -o 'GLIBC_[0-9.]*' || true
done | sort -uV | tail -3
