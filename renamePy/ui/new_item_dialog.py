"""ui/new_item_dialog.py —— 新建文件 / 新建文件夹 对话框。"""
from PySide6.QtCore import Qt
from PySide6.QtWidgets import (
    QButtonGroup, QDialog, QDialogButtonBox, QHBoxLayout, QLabel,
    QLineEdit, QRadioButton, QVBoxLayout,
)

from core import file_ops


class NewItemDialog(QDialog):
    def __init__(self, current_dir, kind: str = "file", parent=None):
        super().__init__(parent)
        self.current_dir = current_dir
        self.created_path = None
        self.setWindowTitle("新建")
        self.setMinimumWidth(380)

        # 类型选择
        self.rb_file = QRadioButton("文件")
        self.rb_dir = QRadioButton("文件夹")
        self.rb_file.setChecked(kind != "dir")
        self.rb_dir.setChecked(kind == "dir")
        group = QButtonGroup(self)
        group.addButton(self.rb_file)
        group.addButton(self.rb_dir)
        group.setExclusive(True)

        type_row = QHBoxLayout()
        type_row.addWidget(self.rb_file)
        type_row.addWidget(self.rb_dir)
        type_row.addStretch()

        self.edit_name = QLineEdit()
        self.edit_name.setPlaceholderText("请输入名称")
        self.lbl_path = QLabel(f"当前路径: {current_dir}")
        self.lbl_path.setWordWrap(True)
        self.lbl_error = QLabel("")
        self.lbl_error.setStyleSheet("color: #c0392b;")
        self.lbl_error.setWordWrap(True)

        buttons = QDialogButtonBox(QDialogButtonBox.Ok |
                                   QDialogButtonBox.Cancel)
        ok_btn = buttons.button(QDialogButtonBox.Ok)
        ok_btn.setText("确定")
        buttons.button(QDialogButtonBox.Cancel).setText("取消")
        buttons.accepted.connect(self._on_accept)
        buttons.rejected.connect(self.reject)

        layout = QVBoxLayout(self)
        layout.addLayout(type_row)
        layout.addWidget(self.edit_name)
        layout.addWidget(self.lbl_path)
        layout.addWidget(self.lbl_error)
        layout.addWidget(buttons)

        self.edit_name.setFocus()

    def _on_accept(self):
        name = self.edit_name.text().strip()
        if not name:
            self.lbl_error.setText("名称不能为空")
            return
        try:
            if self.rb_file.isChecked():
                self.created_path = file_ops.create_file(self.current_dir, name)
            else:
                self.created_path = file_ops.create_dir(self.current_dir, name)
        except file_ops.FsError as e:
            self.lbl_error.setText(str(e))
            return
        self.accept()