"""两次可复现的小实验，只修改临时副本或内存中的字符串。先跑 bash scratch/mini.sh。"""
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EXAMPLE = ROOT / "bench/examples/VectorAdd"
os.chdir(ROOT)
os.environ["CUDA_VISIBLE_DEVICES"] = ""
os.environ.setdefault("LEAN_NUM_THREADS", "8")
os.environ["PATH"] = str(Path.home() / ".elan/bin") + os.pathsep + os.environ["PATH"]


def result(args, content=None):
    return subprocess.run(args, input=content, text=True, stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT)


def expect_ok(proc):
    if proc.returncode:
        raise SystemExit("原样检查失败。请先在项目根目录运行 bash scratch/mini.sh\n" + proc.stdout)


def expect_rejection(proc, message):
    if not proc.returncode or message not in proc.stdout:
        raise SystemExit("没有看到预期的报错，请核对版本和原始文件。\n" + proc.stdout)
    lines = proc.stdout[proc.stdout.index(message):].splitlines()
    print(lines[0])
    for line in lines[1:]:
        if line.startswith("⊢"):
            print(line)
            break


print("实验一　只把 Python 原版改成 x - y，Lean 内核仍是 x + y。", flush=True)
with tempfile.TemporaryDirectory(dir=ROOT / "scratch") as temp:
    copy = Path(temp) / "VectorAdd"
    shutil.copytree(EXAMPLE, copy)
    cmd = [sys.executable, "-B", "-m", "scripts.bench.generate_jit_correspondence",
           str(copy.relative_to(ROOT))]
    expect_ok(result(cmd))
    py = copy / "VectorAdd.py"
    py.write_text(py.read_text().replace("output = x + y", "output = x - y", 1))
    expect_rejection(result(cmd), "No exact source pair")
print("源码对照已发现两边不一致。\n")

print("实验二　保持两个内核不变，只把原版实数规格改成 xs i - ys i。", flush=True)
real = (ROOT / "scratch/Mini.lean").read_text()
cmd = ["lake", "env", "lean", "--stdin"]
expect_ok(result(cmd, real))
wrong = real.replace("= some (xs i + ys i)", "= some (xs i - ys i)", 1)
expect_rejection(result(cmd, wrong), "error: unsolved goals")
print("原来的证明给出加法结果，无法满足减法规格。两次预期失败均已观察到，仓库源码没有改动。")
