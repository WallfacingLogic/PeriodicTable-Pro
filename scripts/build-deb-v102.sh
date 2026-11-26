#!/usr/bin/env bash
# 构建修复后的 .deb（兼容 glibc 2.28，解除 2.34 依赖）
set -e
cd /mnt/c/Projects/C++/元素周期表
bash scripts/build-deb.sh 1.0.2 "/mnt/c/Projects/C++/元素周期表" 2>&1 | tail -25
