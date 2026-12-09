r"""tests/test_file_ops.py —— core/file_ops.py 自测脚本。

用法: .\.venv\Scripts\python.exe tests\test_file_ops.py
用临时目录验证: 合法/非法名、重名、新建后的存在性。
"""
import sys
import tempfile
from pathlib import Path

# 无论从哪里运行，都能引入项目根目录下的 core 包
_PROJECT_ROOT = str(Path(__file__).resolve().parents[1])
if _PROJECT_ROOT not in sys.path:
    sys.path.insert(0, _PROJECT_ROOT)

from core.file_ops import (FsError, create_dir, create_file, is_valid_name,
                           rename_item)

PASS = 0


def check(cond, msg):
    global PASS
    assert cond, f"FAIL: {msg}"
    PASS += 1
    print(f"  [OK] {msg}")


def test_is_valid_name():
    print("== 名称合法性 ==")
    assert not is_valid_name(""), "空名"
    check(not is_valid_name("a/b.txt"), "拒绝斜杠")
    check(not is_valid_name("a\\b.txt"), "拒绝反斜杠")
    check(not is_valid_name("a:b.txt"), "拒绝冒号")
    check(not is_valid_name("a*b.txt"), "拒绝星号")
    check(not is_valid_name("a?b.txt"), "拒绝问号")
    check(not is_valid_name('a"b.txt'), "拒绝双引号")
    check(not is_valid_name("a<b.txt"), "拒绝尖括号")
    check(not is_valid_name("a|b.txt"), "拒绝竖线")
    check(not is_valid_name("名字."), "拒绝结尾点")
    check(not is_valid_name("名字 "), "拒绝结尾空格")
    check(not is_valid_name("CON"), "拒绝保留名 CON")
    check(not is_valid_name("con.txt"), "拒绝保留名 con.txt")
    check(not is_valid_name("NUL"), "拒绝保留名 NUL")
    check(not is_valid_name("COM1"), "拒绝保留名 COM1")
    check(not is_valid_name("LPT9"), "拒绝保留名 LPT9")
    check(is_valid_name("正常文件.txt"), "正常文件名可用")
    check(is_valid_name("图片"), "中文名可用")
    check(is_valid_name("scan_01"), "下划线可用")


def test_create(tmp: Path):
    print("== 新建文件/目录 ==")
    f = create_file(tmp, "test.txt")
    check(f.exists(), "新建 test.txt 存在")
    try:
        create_file(tmp, "test.txt")
        check(False, "重名应抛异常")
    except FsError:
        check(True, "重名抛 FsError")

    d = create_dir(tmp, "图片")
    check(d.is_dir(), "新建 图片 目录存在")
    try:
        create_dir(tmp, "图片")
        check(False, "目录重名应抛异常")
    except FsError:
        check(True, "目录重名抛 FsError")

    try:
        create_file(tmp, "a/b.txt")
        check(False, "非法名应抛异常")
    except FsError:
        check(True, "非法名抛 FsError")


def test_rename(tmp: Path):
    print("== 重命名 ==")
    f = create_file(tmp, "old.txt")
    new = rename_item(f, "new.txt")
    check(new.name == "new.txt" and new.exists(), "改名成功")
    check(not f.exists(), "旧名不存在")

    try:
        rename_item(new, "old.txt")
        rename_item(new, "old.txt")  # 第二次: old.txt 又存在 -> 冲突
        check(False, "目标已存在应抛异常")
    except FsError:
        check(True, "目标已存在抛 FsError")

    try:
        rename_item(new, "bad:name.txt")
        check(False, "非法新名应抛异常")
    except FsError:
        check(True, "非法新名抛 FsError")


def main():
    with tempfile.TemporaryDirectory(prefix="fs_self_") as td:
        tmp = Path(td)
        test_is_valid_name()
        test_create(tmp)
        test_rename(tmp)
    print(f"\n全部通过 {PASS} 项 ✓")


if __name__ == "__main__":
    main()