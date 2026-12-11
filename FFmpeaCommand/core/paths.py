"""路径相关工具。"""
import os
import sys

OUTPUT_FOLDER = "output"


def default_output() -> str:
    """默认输出目录：与程序 exe 同级的 output 文件夹，拷到哪都能写。"""
    return os.path.join(app_dir(), OUTPUT_FOLDER)


def project_dir() -> str:
    """开发态：项目根目录（本文件 core/ 的上级）。"""
    return os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def app_dir() -> str:
    """运行态：onedir 打包后为 exe 同级目录；开发态为项目根目录。"""
    if getattr(sys, "frozen", False):
        return os.path.dirname(os.path.abspath(sys.executable))
    return project_dir()


def find_binary(name: str) -> str:
    """查找 ffmpeg.exe / ffprobe.exe。

    开发态：项目根/bin/ 下。
    打包态：PyInstaller 6 把 --add-data 放进 exe 同级的 _internal/ 目录，
            旧版本则直接放在 exe 同级，这里都兼容。
    """
    candidates = []
    if getattr(sys, "frozen", False):
        base = app_dir()
        candidates.append(os.path.join(base, "_internal", name))
        candidates.append(os.path.join(base, name))
    candidates.append(os.path.join(project_dir(), "bin", name))
    for candidate in candidates:
        if os.path.isfile(candidate):
            return candidate
    return candidates[0]
