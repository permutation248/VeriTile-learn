#!/usr/bin/env bash
# 从任何目录执行，所有步骤只使用 CPU。出错时停在对应步骤。
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
if [[ -r "$HOME/.elan/env" ]]; then source "$HOME/.elan/env"; fi
export CUDA_VISIBLE_DEVICES=""
export LEAN_NUM_THREADS="${LEAN_NUM_THREADS:-8}"
example=bench/examples/VectorAdd
echo "VeriTile  $(git rev-parse --short HEAD)"
lean --version
echo '[1/5] 对照两个 Python 内核和 Lean 中的函数体'
python3 -B -m scripts.bench.generate_jit_correspondence "$example"
echo '[2/5] 按需编译两个入口及其依赖'
lake build bench.examples.VectorAdd.RealCorrect bench.examples.VectorAdd.FPEquiv
echo '[3/5] 重新检查实数正确性和内存性质'
lake env lean "$example/RealCorrect.lean"
echo '[4/5] 重新检查浮点等价性并显示所用假设'
lake env lean "$example/FPEquiv.lean"
echo '[5/5] 查看一个分块、三个定理的类型与公理依赖'
lake env lean scratch/StartHere.lean
echo 'PASS · VectorAdd 的源码对照、实数正确性与浮点等价性检查均已完成'
