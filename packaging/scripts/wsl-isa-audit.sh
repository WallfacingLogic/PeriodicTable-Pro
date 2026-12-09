#!/bin/bash
# 指令集基线审计（老 CPU 兼容性）
#
# 背景：CMakeLists.txt 曾用 -march=native，在 i5-13500H 上编译出含 AVX2/BMI/FMA
# 的二进制，拿到没有 AVX 的老机器上直接 SIGILL（实测 qemu -cpu Nehalem rc=132）。
# 现在基线是 -march=x86-64（SSE2），本脚本负责每次发版前复核。
#
# 判定口径：
#   主程序 PeriodicTable —— 我们自己编译，必须 0 条 AVX/BMI/FMA，否则硬失败。
#   Qt / libgcrypt 等自带库 —— 上游用运行时 CPU 派发（cpuid 检查后再走 AVX 分支），
#     静态看到 AVX 指令属正常。已在 glibc 2.28 + qemu -cpu Nehalem 下实测 rc=0，
#     所以这里只做记录，不作为失败条件。
#
# 用法：
#   bash wsl-isa-audit.sh <解压后的包目录>
set -uo pipefail

DIR="${1:?用法: wsl-isa-audit.sh <解压后的包目录>}"
BIN="$DIR/PeriodicTable"
[ -f "$BIN" ] || { echo "找不到 $BIN"; exit 1; }

count() {
  # $1=文件 -> 输出 "zmm ymm bmi fma"
  local obj
  obj=$(objdump -d --no-show-raw-insn "$1" 2>/dev/null)
  printf '%s %s %s %s' \
    "$(printf '%s' "$obj" | grep -cE '%zmm')" \
    "$(printf '%s' "$obj" | grep -cE '%ymm')" \
    "$(printf '%s' "$obj" | grep -cE '\b(andn|bextr|blsi|blsr|blsmsk|bzhi|mulx|pdep|pext|rorx|sarx|shlx|shrx|tzcnt)\b')" \
    "$(printf '%s' "$obj" | grep -cE '\bvfmadd|\bvfmsub|\bvfnmadd|\bvfnmsub')"
}

echo "=== 主程序（必须全部为 0，否则老 CPU SIGILL）==="
read -r m_z m_y m_b m_f <<< "$(count "$BIN")"
printf '  %-24s AVX512=%-4s AVX2=%-4s BMI=%-4s FMA=%-4s\n' "PeriodicTable" "$m_z" "$m_y" "$m_b" "$m_f"

echo ""
echo "=== 自带库（上游运行时派发，仅记录）==="
for f in "$DIR"/lib/*.so*; do
  [ -f "$f" ] || continue
  case "$(basename "$f")" in
    libQt6*|libgcrypt*)
      read -r lz ly lb lf <<< "$(count "$f")"
      printf '  %-24s AVX512=%-4s AVX2=%-4s BMI=%-4s FMA=%-4s\n' "$(basename "$f")" "$lz" "$ly" "$lb" "$lf"
      ;;
  esac
done

echo ""
echo "MAX_GLIBC: $(objdump -T "$BIN" 2>/dev/null | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -uV | tail -1)"

if [ "$m_z" -ne 0 ] || [ "$m_y" -ne 0 ] || [ "$m_b" -ne 0 ] || [ "$m_f" -ne 0 ]; then
  echo ""
  echo "结果：失败 —— 主程序含超出 SSE2 基线的指令，检查 CMakeLists.txt 是否又出现 -march=native"
  exit 1
fi
echo "结果：主程序指令集基线 OK（SSE2 / x86-64）"
