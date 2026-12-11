"""主窗口：只负责控件与信号连接，业务逻辑在 core/。"""
import os
import subprocess

from PySide6 import QtCore, QtWidgets

from core.command import resolve_command
from core.paths import default_output, find_binary
from core.runner import FfmpegRunner
from features import FEATURES

VIDEO_FILTER = "视频文件 (*.mp4 *.avi *.mkv *.mov *.flv *.wmv *.m4v);;所有文件 (*)"


class MainWindow(QtWidgets.QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("FFmpeaCommand")
        self.resize(1100, 700)
        self.setMinimumSize(900, 560)

        self.runner = FfmpegRunner(self)
        self.runner.output.connect(self._append_log)
        self.runner.error.connect(self._on_process_error)
        self.runner.finished.connect(self._on_finished)

        self._snapshot_dir = ""
        self._snapshot_files = set()
        self._last_input_dir = default_output()

        central = QtWidgets.QWidget()
        self.setCentralWidget(central)
        root = QtWidgets.QHBoxLayout(central)
        root.setContentsMargins(10, 10, 10, 10)
        root.setSpacing(10)
        root.addWidget(self._build_left(), 1)
        root.addWidget(self._build_center(), 2)
        root.addWidget(self._build_right(), 1)

        self.output_edit.setText(default_output())

    # ---------- 左栏 ----------
    def _build_left(self):
        panel = QtWidgets.QWidget()
        layout = QtWidgets.QVBoxLayout(panel)
        layout.setContentsMargins(0, 0, 0, 0)

        file_box = QtWidgets.QGroupBox("选择视频")
        file_layout = QtWidgets.QVBoxLayout(file_box)

        input_row = QtWidgets.QHBoxLayout()
        input_row.addWidget(QtWidgets.QLabel("输入"))
        self.input_edit = QtWidgets.QLineEdit()
        self.input_edit.setReadOnly(True)
        self.input_edit.setPlaceholderText("未选择输入视频")
        self.input_btn = QtWidgets.QPushButton("选择...")
        self.input_btn.clicked.connect(self._on_pick_input)
        input_row.addWidget(self.input_edit, 1)
        input_row.addWidget(self.input_btn)
        file_layout.addLayout(input_row)

        output_row = QtWidgets.QHBoxLayout()
        output_row.addWidget(QtWidgets.QLabel("输出"))
        self.output_edit = QtWidgets.QLineEdit()
        self.output_edit.setReadOnly(True)
        self.output_edit.setPlaceholderText(f"默认：{default_output()}")
        self.output_btn = QtWidgets.QPushButton("选择...")
        self.output_btn.clicked.connect(self._on_pick_output)
        output_row.addWidget(self.output_edit, 1)
        output_row.addWidget(self.output_btn)
        file_layout.addLayout(output_row)
        layout.addWidget(file_box)

        func_box = QtWidgets.QGroupBox("功能选择")
        func_layout = QtWidgets.QVBoxLayout(func_box)
        for feature in FEATURES:
            btn = QtWidgets.QPushButton(feature.name)
            btn.clicked.connect(lambda checked=False, f=feature: self._apply_feature(f))
            func_layout.addWidget(btn)
        func_layout.addStretch(1)
        layout.addWidget(func_box, 1)
        return panel

    # ---------- 中栏 ----------
    def _build_center(self):
        panel = QtWidgets.QWidget()
        layout = QtWidgets.QVBoxLayout(panel)
        layout.setContentsMargins(0, 0, 0, 0)

        cmd_box = QtWidgets.QGroupBox("命令")
        cmd_layout = QtWidgets.QVBoxLayout(cmd_box)
        self.cmd_edit = QtWidgets.QPlainTextEdit()
        self.cmd_edit.setPlainText('ffmpeg -i "{input}" -c copy "{output}"')
        cmd_layout.addWidget(self.cmd_edit)
        layout.addWidget(cmd_box, 2)

        self.run_btn = QtWidgets.QPushButton("开始处理")
        self.run_btn.clicked.connect(self._on_run)
        layout.addWidget(self.run_btn)

        log_box = QtWidgets.QGroupBox("执行输出")
        log_layout = QtWidgets.QVBoxLayout(log_box)
        self.log_edit = QtWidgets.QTextEdit()
        self.log_edit.setReadOnly(True)
        self.log_edit.setPlaceholderText("执行日志将显示在这里")
        log_layout.addWidget(self.log_edit)
        layout.addWidget(log_box, 3)
        return panel

    # ---------- 右栏 ----------
    def _build_right(self):
        panel = QtWidgets.QWidget()
        layout = QtWidgets.QVBoxLayout(panel)
        layout.setContentsMargins(0, 0, 0, 0)
        result_box = QtWidgets.QGroupBox("输出视频结果")
        result_layout = QtWidgets.QVBoxLayout(result_box)
        self.result_list = QtWidgets.QListWidget()
        self.result_list.itemClicked.connect(self._on_open_result)
        result_layout.addWidget(self.result_list)
        layout.addWidget(result_box)
        return panel

    # ---------- 槽函数 ----------
    def _on_pick_input(self):
        path, _ = QtWidgets.QFileDialog.getOpenFileName(
            self, "选择视频", self._last_input_dir, VIDEO_FILTER
        )
        if path:
            self.input_edit.setText(path)
            self._last_input_dir = os.path.dirname(path)

    def _on_pick_output(self):
        path = QtWidgets.QFileDialog.getExistingDirectory(
            self, "选择输出目录", self.output_edit.text() or default_output()
        )
        if path:
            self.output_edit.setText(path)

    def _apply_feature(self, feature):
        self.cmd_edit.setPlainText(feature.command)

    def _append_log(self, text):
        if not text:
            return
        self.log_edit.insertPlainText(text)
        scroll = self.log_edit.verticalScrollBar()
        scroll.setValue(scroll.maximum())

    def _on_process_error(self, message):
        self._append_log(f"\n[进程错误] {message}\n")

    def _on_finished(self, exit_code):
        self.run_btn.setEnabled(True)
        self._append_log(f"\n[结束] 退出码 {exit_code}\n")
        directory = self._snapshot_dir
        if directory and os.path.isdir(directory):
            current = set(os.listdir(directory))
            for name in sorted(current - self._snapshot_files):
                full = os.path.join(directory, name)
                if os.path.isfile(full):
                    size = os.path.getsize(full)
                    item = QtWidgets.QListWidgetItem(f"{name}  ({size / 1024:.1f} KB)\n{full}")
                    item.setData(QtCore.Qt.ItemDataRole.UserRole, full)
                    self.result_list.addItem(item)

    def _on_run(self):
        if self.runner.is_running():
            QtWidgets.QMessageBox.information(self, "提示", "正在执行中。")
            return

        input_path = self.input_edit.text().strip()
        output_dir = self.output_edit.text().strip() or default_output()
        command = self.cmd_edit.toPlainText().strip()

        if not input_path or not os.path.isfile(input_path):
            QtWidgets.QMessageBox.warning(self, "提示", "请先选择有效的输入视频。")
            return
        if not command:
            QtWidgets.QMessageBox.warning(self, "提示", "命令框不能为空。")
            return

        try:
            os.makedirs(output_dir, exist_ok=True)
        except OSError as exc:
            QtWidgets.QMessageBox.warning(self, "提示", f"无法创建输出目录：\n{exc}")
            return

        try:
            program, args = resolve_command(command, input_path, output_dir)
        except ValueError as exc:
            QtWidgets.QMessageBox.warning(self, "提示", f"命令解析失败：\n{exc}")
            return
        if not os.path.isfile(program):
            QtWidgets.QMessageBox.warning(self, "提示", f"找不到可执行文件：\n{program}")
            return

        self._snapshot_dir = output_dir
        self._snapshot_files = set(os.listdir(output_dir))
        self.log_edit.clear()
        self._append_log(f"$ {command}\n")
        self.run_btn.setEnabled(False)
        self.runner.start(program, args)

    def _on_open_result(self, item):
        path = item.data(QtCore.Qt.ItemDataRole.UserRole)
        if path and os.path.exists(path):
            subprocess.Popen(["explorer", os.path.dirname(path)])
