"""core/runner.py —— 调用外部 exe/ps1/bat 的统一封装。

界面层只需调用 run_tool("rename.exe", arg1, arg2) 这样干净的接口；
开发 / 打包后的路径差异统一由 paths.py 处理。
"""
import os
import subprocess

from core import paths


class ToolError(RuntimeError):
    """外部工具执行失败，message 可直接展示给用户。"""


def run_tool(name: str, *args, timeout: float | None = 60) -> str:
    """执行 bin/ 下的外部工具，返回去掉首尾空白的 stdout。

    工具不存在、启动失败、超时或返回码非 0 时抛 ToolError。
    """
    exe = os.path.join(paths.BIN_DIR, name)
    if not os.path.isfile(exe):
        raise ToolError(f"外部工具不存在：{name}（应放在 bin 目录）")
    cmd = [exe, *(str(a) for a in args)]
    try:
        proc = subprocess.run(
            cmd, capture_output=True, text=True,
            encoding="utf-8", errors="replace", timeout=timeout)
    except subprocess.TimeoutExpired:
        raise ToolError(f"外部工具超时：{name}") from None
    except OSError as exc:
        raise ToolError(f"外部工具启动失败：{name}（{exc}）") from exc
    if proc.returncode != 0:
        detail = (proc.stderr or proc.stdout).strip()
        raise ToolError(f"外部工具返回码 {proc.returncode}：{name}\n{detail}")
    return proc.stdout.strip()