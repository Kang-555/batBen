"""ui/rename_dialog.py —— 批量重命名对话框（含预览表格）。"""
from pathlib import Path

from PySide6.QtCore import Qt, QTimer
from PySide6.QtWidgets import (
    QCheckBox, QDialog, QFileDialog, QHBoxLayout, QHeaderView, QLabel,
    QLineEdit, QMessageBox, QPushButton, QTableWidget, QTableWidgetItem,
    QVBoxLayout,
)

from core import file_ops
from core.batch_rename import RenameRule, execute_plan, plan_renames

class RenameDialog(QDialog):
    def __init__(self, current_dir, parent=None):
        super().__init__(parent)
        self.current_dir = Path(current_dir)
        self.items = []
        self.setWindowTitle("批量重命名")
        self.resize(680, 560)

        # --- 目录行 ---
        self.lbl_dir = QLabel(str(self.current_dir))
        btn_change = QPushButton("更改...")
        btn_change.clicked.connect(self._choose_dir)
        self.btn_refresh = QPushButton("刷新")
        self.btn_refresh.clicked.connect(self._recompute)
        dir_row = QHBoxLayout()
        dir_row.addWidget(QLabel("目录:"))
        dir_row.addWidget(self.lbl_dir, 1)
        dir_row.addWidget(btn_change)
        dir_row.addWidget(self.btn_refresh)

        # --- 规则区 ---
        self.chk_prefix = QCheckBox("前缀")
        self.edit_prefix = QLineEdit()
        self.edit_prefix.setPlaceholderText("如 扫描件_")

        self.chk_suffix = QCheckBox("后缀")
        self.edit_suffix = QLineEdit()
        self.edit_suffix.setPlaceholderText("扩展名前")

        self.chk_replace = QCheckBox("替换")
        self.edit_replace_old = QLineEdit()
        self.edit_replace_old.setPlaceholderText("旧串")
        self.edit_replace_new = QLineEdit()
        self.edit_replace_new.setPlaceholderText("新串")

        self.chk_number = QCheckBox("编号")
        self.edit_start = QLineEdit("1")
        self.edit_start.setMaximumWidth(60)
        self.edit_pad = QLineEdit()
        self.edit_pad.setPlaceholderText("自动")
        self.edit_pad.setMaximumWidth(60)

        self.edit_filter = QLineEdit()
        self.edit_filter.setPlaceholderText(r"*.jpg，留空 = 全部")

        row1 = QHBoxLayout()
        row1.addWidget(self.chk_prefix)
        row1.addWidget(self.edit_prefix, 1)
        row1.addSpacing(20)
        row1.addWidget(self.chk_suffix)
        row1.addWidget(self.edit_suffix, 1)

        row2 = QHBoxLayout()
        row2.addWidget(self.chk_replace)
        row2.addWidget(self.edit_replace_old, 1)
        row2.addWidget(QLabel("→"))
        row2.addWidget(self.edit_replace_new, 1)

        row3 = QHBoxLayout()
        row3.addWidget(self.chk_number)
        row3.addWidget(QLabel("起始"))
        row3.addWidget(self.edit_start)
        row3.addSpacing(10)
        row3.addWidget(QLabel("位数"))
        row3.addWidget(self.edit_pad)
        row3.addStretch()

        row4 = QHBoxLayout()
        row4.addWidget(QLabel("过滤:"))
        row4.addWidget(self.edit_filter, 1)

        # --- 预览表格 ---
        self.table = QTableWidget(0, 3, self)
        self.table.setHorizontalHeaderLabels(["原名称", "", "新名称"])
        self.table.verticalHeader().setVisible(False)
        self.table.setEditTriggers(QTableWidget.NoEditTriggers)
        self.table.setAlternatingRowColors(True)
        hdr = self.table.horizontalHeader()
        hdr.setSectionResizeMode(0, QHeaderView.Stretch)
        hdr.setSectionResizeMode(2, QHeaderView.Stretch)

        # --- 底部按钮 ---
        self.btn_apply = QPushButton("应用更改")
        self.btn_apply.clicked.connect(self._apply)
        cancel_btn = QPushButton("取消")
        cancel_btn.clicked.connect(self.reject)
        btns = QHBoxLayout()
        btns.addStretch()
        btns.addWidget(self.btn_apply)
        btns.addWidget(cancel_btn)

        layout = QVBoxLayout(self)
        layout.addLayout(dir_row)
        layout.addLayout(row1)
        layout.addLayout(row2)
        layout.addLayout(row3)
        layout.addLayout(row4)
        layout.addWidget(self.table, 1)
        layout.addLayout(btns)

        # 任何规则变化 → 防抖 300ms 重新预览
        self._debounce = QTimer(self)
        self._debounce.setSingleShot(True)
        self._debounce.setInterval(300)
        self._debounce.timeout.connect(self._recompute)

        for w in (self.chk_prefix, self.chk_suffix, self.chk_replace,
                  self.chk_number):
            w.toggled.connect(self._schedule)
        for w in (self.edit_prefix, self.edit_suffix, self.edit_replace_old,
                  self.edit_replace_new, self.edit_start, self.edit_pad,
                  self.edit_filter):
            w.textChanged.connect(self._schedule)

        self._recompute()

    # ---------- 内部 ----------
    def _schedule(self, *_):
        self._debounce.start()

    def _choose_dir(self):
        d = QFileDialog.getExistingDirectory(
            self, "选择目录", str(self.current_dir))
        if d:
            self.current_dir = Path(d)
            self.lbl_dir.setText(str(self.current_dir))
            self._recompute()

    def _rule(self) -> RenameRule:
        try:
            start = int(self.edit_start.text() or "1")
        except ValueError:
            start = 1
        try:
            pad = int(self.edit_pad.text() or "0")
        except ValueError:
            pad = 0
        return RenameRule(
            prefix=self.edit_prefix.text() if self.chk_prefix.isChecked() else "",
            suffix=self.edit_suffix.text() if self.chk_suffix.isChecked() else "",
            replace_old=(self.edit_replace_old.text()
                         if self.chk_replace.isChecked() else ""),
            replace_new=self.edit_replace_new.text(),
            numbering=self.chk_number.isChecked(),
            start=max(0, start),
            pad=max(0, pad),
            filter=self.edit_filter.text().strip(),
        )

    def _recompute(self):
        try:
            _, files = file_ops.list_entries(self.current_dir)
            self.items = plan_renames(files, self._rule())
        except Exception as e:  # 目录失效等
            QMessageBox.warning(self, "批量重命名", str(e))
            self.items = []

        has_conflict = any(i.conflict for i in self.items)
        self.btn_apply.setEnabled(bool(self.items) and not has_conflict)

        self.table.setRowCount(0)
        self.table.setRowCount(len(self.items))
        for row, it in enumerate(self.items):
            old_item = QTableWidgetItem(it.old_path.name)
            arrow = QTableWidgetItem(" → ")
            new_item = QTableWidgetItem(it.new_name)
            if it.conflict:
                old_item.setForeground(Qt.red)
                new_item.setForeground(Qt.red)
                new_item.setText(it.new_name + "  冲突!")
            self.table.setItem(row, 0, old_item)
            self.table.setItem(row, 1, arrow)
            self.table.setItem(row, 2, new_item)

    def _apply(self):
        try:
            done, skipped = execute_plan(self.items)
        except RuntimeError as e:
            QMessageBox.warning(self, "批量重命名", str(e))
            self._recompute()
            return
        QMessageBox.information(
            self, "批量重命名",
            f"完成: 改名 {done} 个, 冲突跳过 {skipped} 个")
        self.accept()