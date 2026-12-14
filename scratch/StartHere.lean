import bench.examples.VectorAdd.RealCorrect
import bench.examples.VectorAdd.FPEquiv

/- 在 VS Code 中按 Ctrl+` 打开远端终端，执行 bash scratch/vectoradd.sh。
   光标放到 #eval 或 #check 行查看 Lean Infoview。按 F12 跳到定义。 -/

open VeriTile.Bench.Examples
open VeriTile.Bench.Examples.VectorAdd
open VeriTile.Bench.Examples.VectorAddFPEquiv

-- 1. 按 IO.lean 的 pid * B + lane 算一个例子。改动这两个数再观察下标。
--    这是地址示意，不会启动 GPU。B = 4、pid = 2 时应得到 [8, 9, 10, 11]。
#eval let B := 4; let pid := 2; (List.range B).map (fun lane => pid * B + lane)

-- 2. F12 进入两个内核，找出 x + y 和 y + x。再看 addIO 里的 read1、read2、write。
#check Kernels.add_kernel
#check Kernels.add_commuted_kernel
#check addIO
-- 从项目真实的 IO 定义计算读写起点，三个值都应为 8。
#reduce (addIO 4).read1 2
#reduce (addIO 4).read2 2
#reduce (addIO 4).write 2
#check VeriTile.Triton.KernelIO₂.Implements

-- 3. 两个实数规约都要求每个位置写回 xs i + ys i。注意原版的正块长条件 hB。
#check add_kernel_correctness
#check add_kernel_optimized_correctness
-- 把原版定理专门用于块长 4，by decide 为 0 < 4 提供证明。
#check add_kernel_correctness 4 (by decide)

-- 4. 两个程序在浮点模型下的对照。沿 original → additionSite 查看有限值条件。
#check original
#check additionSite
#check add_kernel_equiv

-- 5. 下面展示 Lean 公理依赖。FP 规则假设请另看 FPEquiv.lean 中的 #print_fp_assumptions。
#print axioms add_kernel_correctness
#print axioms add_kernel_optimized_correctness
#print axioms add_kernel_equiv
