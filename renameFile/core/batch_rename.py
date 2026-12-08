"""core/batch_rename.py —— 批量重命名规则 + 预览计划 + 冲突检测（移植自 rename.cpp）。"""
import os
import re
from dataclasses import dataclass
from pathlib import Path


@dataclass
class RenameRule:
    prefix: str = ""
    suffix: str = ""
    replace_old: str = ""
    replace_new: str = ""
    numbering: bool = False      # 编号模式：忽略前缀/后缀
    start: int = 1
    pad: int = 0                 # 0 = 自动最小位数
    filter: str = ""             # glob，如 *.jpg，空 = 全部


@dataclass
class PlanItem:
    old_path: Path
    new_name: str
    conflict: bool = False       # 目标已存在


def glob_to_regex(pattern: str) -> "re.Pattern[str]":
    """把 glob 转成正则（转义正则特殊字符），移植自 rename.cpp 的 globToRegex。"""
    out = []
    for c in pattern:
        if c == "*":
            out.append(".*")
        elif c == "?":
            out.append(".")
        elif c in '\\^$.|+()[]{}':
            out.append("\\" + c)
        else:
            out.append(c)
    return re.compile("".join(out), re.IGNORECASE)


def pad_number(n: int, pad: int) -> str:
    return str(n).zfill(pad) if pad > 0 else str(n)


def plan_renames(files, rule: RenameRule):
    """按规则为 files 计算全部新名，返回 PlanItem 列表（含冲突标记）。

    跳过: 新名 == 原名 的文件。
    冲突: 目标路径已存在（且不是自己）。
    """
    items = []
    name_to_index = {}

    rx = glob_to_regex(rule.filter) if rule.filter else None
    for p in files:
        if not p.is_file():
            continue
        name = p.name
        if rx and not rx.fullmatch(name):
            continue
        old_name = p.stem
        ext = p.suffix

        if rule.numbering:
            new_stem = pad_number(rule.start + len(items), rule.pad)
        else:
            new_stem = rule.prefix + old_name + rule.suffix
            if rule.replace_old:  # 全量替换子串
                new_stem = new_stem.replace(rule.replace_old, rule.replace_new)

        new_name = new_stem + ext
        if new_name == name:
            continue  # 无变化跳过

        target = p.with_name(new_name)
        conflict = target.exists()
        items.append(PlanItem(old_path=p, new_name=new_name, conflict=conflict))

    return items


def execute_plan(items):
    """执行无冲突项；任一失败则逆序回滚已改名项。返回 (成功数, 冲突跳过的计划数)。"""
    done: list[tuple[Path, Path]] = []
    skipped_conflicts = 0
    try:
        for item in items:
            if item.conflict:
                skipped_conflicts += 1
                continue
            target = item.old_path.with_name(item.new_name)
            if target.exists():
                raise FileExistsError(f"目标已存在: {target.name}")
            os.replace(item.old_path, target)
            done.append((item.old_path, target))
    except Exception as exc:
        # 简单回滚：按逆序把已成功的改回原名
        for old, new in reversed(done):
            try:
                os.replace(new, old)
            except OSError:
                pass
        raise RuntimeError(f"重命名失败，已回滚 {len(done)} 项: {exc}") from exc
    return len(done), skipped_conflicts