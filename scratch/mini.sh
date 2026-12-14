#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
if [[ -r "$HOME/.elan/env" ]]; then source "$HOME/.elan/env"; fi
export CUDA_VISIBLE_DEVICES="" LEAN_NUM_THREADS="${LEAN_NUM_THREADS:-6}"
echo '[1/3] 对照 Python 源码和 Lean 内核'
python3 -B -m scripts.bench.generate_jit_correspondence bench/examples/VectorAdd
echo '[2/3] 只构建内核和执行语义'
lake --log-level=error build bench.examples.VectorAdd.Kernels VeriTile.Triton.Semantics
echo '[3/3] 检查逐元素实数加法，打印定理和公理依赖'
lake env lean scratch/Mini.lean
echo 'PASS · VectorAdd 逐元素实数加法证明通过'
