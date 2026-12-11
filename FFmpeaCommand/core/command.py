"""命令解析：占位符替换、分词、可执行文件路径解析。"""
import os
import shlex

from core.paths import find_binary


def resolve_command(command: str, input_path: str, output_dir: str) -> tuple[str, list[str]]:
    """把命令框文本解析为 (program绝对路径, 参数列表)。

    - {input}  -> 用户选择的输入视频完整路径
    - {output} -> 输出目录下、以输入文件主命名的路径（不含扩展名）
    """
    stem = os.path.splitext(os.path.basename(input_path))[0]
    output_base = os.path.join(output_dir, stem)
    text = command.strip().replace("{input}", input_path).replace("{output}", output_base)

    tokens = shlex.split(text, posix=False)
    tokens = [t.strip('"') for t in tokens]
    if not tokens:
        raise ValueError("命令为空")

    name = tokens[0].lower()
    if name in ("ffmpeg", "ffmpeg.exe", "ffprobe", "ffprobe.exe"):
        program = find_binary(tokens[0] if tokens[0].lower().endswith(".exe") else tokens[0] + ".exe")
    else:
        program = tokens[0]

    return program, tokens[1:]
