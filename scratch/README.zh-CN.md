# VeriTile 入门 · 只验证一次向量加法

**先跑最小示例。** 在 VS Code 的远程项目窗口，点「终端 → 新建终端」，运行以下两行。

```bash
cd ~/projects/VeriTile
bash scratch/mini.sh
```

在这台服务器已有依赖缓存的情况下，实测约 **21 秒**。成功时最后会看到 `PASS · VectorAdd 逐元素实数加法证明通过`。脚本只使用 CPU，GPU 对子进程不可见。无需安装 Python 版 Triton，也无需启动训练任务。

## 先看懂这三步

| 步骤 | 运行的内容 | 成功意味着什么 |
| --- | --- | --- |
| 1. 对照源码 | [VectorAdd.py](../bench/examples/VectorAdd/VectorAdd.py) 和 [Kernels.lean](../bench/examples/VectorAdd/Kernels.lean) | `PASS`、`source_pairs: 2` 表示两个内核的函数体分别匹配。`proof_acceptance: false` 表示这一阶段只对照源码。 |
| 2. 构建依赖 | `lake build` 编译内核和 [执行语义](../VeriTile/Triton/Semantics.lean) | Lean 能理解 `tl.load`、加法和 `tl.store` 对程序状态的影响。已有构建结果会复用。 |
| 3. 检查定理 | `lake env lean scratch/Mini.lean` | 在块长为正、两个输入窗口已装载的前提下，原版内核执行后，块内每个位置读出的实数都等于两个输入对应位置之和。 |

## 在 Mini.lean 里跟一次数据流

[Mini.lean](Mini.lean) 是本次部署附带的精简入口。它直接引用仓库的内核、`exec` 和内存读写引理，只摘出 [Common.lean](../VeriTile/Examples/Common.lean) 中的两个定义及 [Proofs/Real.lean](../bench/examples/VectorAdd/Proofs/Real.lean) 中的 `add_kernel_correct` 证明。项目版本是 `09aade9`，工具链是 Lean 4.29.0。

将光标放到下列各行看 Lean Infoview。把光标放在名称上按 F12 或按住 ⌘ 单击，可跳到定义。

| 行号 | 看什么 |
| --- | --- |
| 13–14 | `add_kernel` 从哪里来？`B=4`、`pid=2` 时起点是 8，四个下标是 `[8, 9, 10, 11]`。把 `pid` 改成 3，观察它们如何变成 `[12, 13, 14, 15]`。 |
| 17–24 | `InputLoadedAt` 指定两个输入窗口已经装入对应位置。`observeAt` 读取执行后输出窗口的值。 |
| 31–39 | 先读定理。关键是 `∀ i` 和 `some (xs i + ys i)`，分别表示每个位置和该位置的预期结果。 |
| 40–50 | 逐步看证明目标的变化。先证明不同位置写到不同地址，再展开执行语义，用写入后读回的引理化简。 |
| 53–54 | `#check` 打印结论，`#print axioms` 列出逻辑公理。此次输出为 `propext`、`Classical.choice`、`Quot.sound`。 |

例如输入窗口是 `[1, 2, 3, 4]` 和 `[10, 20, 30, 40]`，手算得到 `[11, 22, 33, 44]`。这组数只是帮助理解。Lean 检查的定理对所有满足前提的输入成立。`#eval` 显示的是地址示意，不会启动 GPU。

## 两个可以复现的错误

```bash
python3 scratch/try_errors.py
```

- 只把 Python 原版改成减法，Lean 内核仍然做加法。源码对照报告 `No exact source pair`，说明两份程序已经脱节。
- 保持内核不变，只把定理里的目标改成减法。Lean 报告 `unsolved goals`，因为原来的证明只能推出加法结果。

脚本先验证原版，再对临时副本和内存中的文本做改动。两次预期报错都出现后脚本成功退出。不会覆盖源码。

## 想逐条跑时

```bash
cd ~/projects/VeriTile
export LEAN_NUM_THREADS=6
python3 -B -m scripts.bench.generate_jit_correspondence bench/examples/VectorAdd
lake build bench.examples.VectorAdd.Kernels VeriTile.Triton.Semantics
lake env lean scratch/Mini.lean
```

`lake build` 后跟模块名，`lake env lean` 后跟文件路径。如要从本地终端重新打开远程项目，请将下面的 SSH 别名和用户名换成自己的配置。

```bash
code --folder-uri "vscode-remote://ssh-remote+<SSH别名>/home/<用户名>/projects/VeriTile"
```

## 最小示例之外

这个例子没有尾块掩码。假设向量只有 10 个元素，第三个长度为 4 的块会访问下标 10、11，不能直接套用上面的输入前提。最小证明也没有检查完整的内存安全、浮点等价性、PTX 或 A100 的实际计算结果。

完整 VectorAdd 有两个独立的证明入口。它们需要更多公共依赖，首次编译会慢很多。最小练习可以单独完成。

- [RealCorrect.lean](../bench/examples/VectorAdd/RealCorrect.lean) 通过 [IO.lean](../bench/examples/VectorAdd/IO.lean) 和 [KernelIO₂.Implements](../VeriTile/Triton/Memory/KernelSpec/Basic.lean) 补充地址映射、边界、输出窗口外内存保持等性质。
- [FPEquiv.lean](../bench/examples/VectorAdd/FPEquiv.lean) 讨论在加法处操作数为有限 FP32 值时，把 `x + y` 换成 `y + x` 是否保持行为。这与性能高低无关。

在项目根目录运行 `bash scratch/vectoradd.sh` 可重跑完整检查。`scratch/` 中的练习由本学习仓库提供，原始项目见 [VeriInfra-Lab/VeriTile](https://github.com/VeriInfra-Lab/VeriTile)。
