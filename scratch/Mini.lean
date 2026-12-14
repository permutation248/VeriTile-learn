import bench.examples.VectorAdd.Kernels
import VeriTile.Triton.Semantics

/- 先在终端运行 bash scratch/mini.sh，再把光标放在证明的各行查看 Infoview。
   本文件摘取 VeriTile 09aade9 的逐元素证明，沿用上游 MIT 许可证。
   直接使用项目的 add_kernel 与 exec。这里只证明实数输出值，完整的内存与 FP 检查另行构建。 -/

namespace VectorAddMini
open VeriTile.Triton
open VeriTile.Bench.Examples.VectorAdd.Kernels

-- 第一步，读 Kernels.lean。F12 跳转到原始内核。算算 B=4、pid=2 访问哪些元素。
#check add_kernel
#eval let B := 4; let pid := 2; (List.range B).map (fun i => pid * B + i)

-- 第二步，输入窗口和观察结果。以下两项来自 VeriTile/Examples/Common.lean。
def InputLoadedAt (s : BlockState) (region : RegionName)
    (N : Nat) (xs : Fin N → ℝ) : Prop :=
  ∀ i : Fin N, s.readMem region (s.pid * N + i.val) = xs i

noncomputable def observeAt
    (sf : Option BlockState) (region : RegionName)
    (N : Nat) (basePid : Nat) (i : Fin N) : Option ℝ :=
  sf.map (·.readMem region (basePid * N + i.val))

attribute [local simp] VeriTile.Triton.ComputeExpr.toAlgorithm?
  VeriTile.Triton.ComputeOp.toAlgorithm? VeriTile.Triton.ComputeDType.eraseDType

-- 第三步，直接检查上游 Proofs/Real.lean 中 add_kernel_correct 这一条引理。
-- 对任意正块长、任意满足输入条件的状态和每个块内位置 i，执行后读到 xs i + ys i。
theorem add_kernel_correct
    (xReg yReg outReg : RegionName)
    (blockSize : Nat) (_hBlockSize : 0 < blockSize)
    (s : BlockState) (xs ys : Fin blockSize → ℝ)
    (_h_x : InputLoadedAt s xReg blockSize xs)
    (_h_y : InputLoadedAt s yReg blockSize ys) :
    ∀ i : Fin blockSize,
      observeAt (exec (add_kernel xReg yReg outReg blockSize) s) outReg blockSize s.pid i
        = some (xs i + ys i) := by
  intro i
  have h_inj : Function.Injective
      (fun idx : TileIndex [blockSize] => s.pid * blockSize + idx.1.val) := by
    rintro ⟨a, _⟩ ⟨b, _⟩ hab
    obtain rfl : a = b := Fin.ext (Nat.add_left_cancel hab)
    rfl
  simp [observeAt, exec, add_kernel, stepStmts, stepStmt, Tile.bop,
        NumericDType.add, NumericDType.mul]
  unfold InputLoadedAt at _h_x _h_y
  rw [BlockState.scatter_readback_nd _ _ _ h_inj (i, PUnit.unit)]
  simp [_h_x, _h_y]

-- 第四步，查看定理和公理依赖。把上面结论的 + 改成 - 会导致证明失败。
#check add_kernel_correct
#print axioms add_kernel_correct
end VectorAddMini
