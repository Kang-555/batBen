"""core/file_ops.py —— 新建文件/目录、单个重命名、名称合法性校验。

不依赖界面，可供界面层与测试模块复用。
"""
import os
from pathlib import Path

# Windows 文件名非法字符
INVALID_CHARS = set('\\/:*?"<>|')
# Windows 保留设备名（不区分大小写，含扩展名也无效）
RESERVED_NAMES = {
    "CON", "PRN", "AUX", "NUL",
    *(f"COM{i}" for i in range(1, 10)),
    *(f"LPT{i}" for i in range(1, 10)),
}


class FsError(Exception):
    """文件操作失败，message 可直接展示给用户。"""


def is_valid_name(name: str) -> bool:
    """名称合法性：拒绝非法字符、结尾的点/空格、Windows 保留设备名。"""
    if not isinstance(name, str) or not name:
        return False
    if name.strip() != name:
        return False
    if any(c in INVALID_CHARS for c in name):
        return False
    if name.endswith(".") or name.endswith(" "):
        return False
    # 含扩展名时取其前缀（"CON.txt" 同样非法）
    stem = name.split(".")[0]
    if stem.upper() in RESERVED_NAMES:
        return False
    return True


def _validate(name: str) -> None:
    if not is_valid_name(name):
        raise FsError(f"名称不合法：{name}")


def create_file(dir_path, name: str) -> Path:
    """在 dir_path 下新建文件；已存在或非法则抛 FsError。"""
    _validate(name)
    target = Path(dir_path) / name
    if target.exists():
        raise FsError(f"已存在：{name}")
    target.touch()
    return target


def create_dir(dir_path, name: str) -> Path:
    """在 dir_path 下新建目录；已存在或非法则抛 FsError。"""
    _validate(name)
    target = Path(dir_path) / name
    if target.exists():
        raise FsError(f"已存在：{name}")
    target.mkdir()
    return target


def rename_item(path, new_name: str) -> Path:
    """单个重命名。目标已存在/非法抛 FsError；用 os.replace 原子改名。"""
    _validate(new_name)
    path = Path(path)
    target = path.parent / new_name
    if target == path:
        return path
    if target.exists():
        raise FsError(f"目标已存在：{new_name}")
    os.replace(path, target)
    return target


def list_entries(dir_path):
    """返回该目录下的 (目录列表, 文件列表)。"""
    base = Path(dir_path)
    dirs, files = [], []
    for p in base.iterdir():
        if p.is_dir():
            dirs.append(p)
        else:
            files.append(p)
    dirs.sort(key=lambda p: p.name.lower())
    files.sort(key=lambda p: p.name.lower())
    return dirs, files