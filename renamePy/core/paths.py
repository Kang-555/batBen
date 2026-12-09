"""core/paths.py —— 开发环境 / PyInstaller 打包后的路径统一解析。

打包后（onefile）资源在 sys._MEIPASS 临时解压目录，
开发时在项目根目录。统一在这里处理，避免到处散落判断。
"""
import os
import sys


def resource_path(relative: str) -> str:
    """返回 relative 在当前运行方式下的绝对路径。"""
    if hasattr(sys, "_MEIPASS"):
        base = sys._MEIPASS
    else:
        # core/paths.py 的上级即项目根目录
        base = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    return os.path.join(base, relative)


BIN_DIR = resource_path("bin")
RESOURCE_DIR = resource_path("resources")