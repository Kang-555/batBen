"""ui/main_window.py —— 主窗口：目录树 + 文件列表 + 菜单/工具栏。"""
from datetime import datetime
from pathlib import Path

from PySide6.QtCore import QDir, QFileInfo, QModelIndex, Qt
from PySide6.QtGui import QAction, QKeySequence
from PySide6.QtWidgets import (
    QAbstractItemView, QFileSystemModel, QHeaderView, QMainWindow,
    QMessageBox, QMenu, QSplitter, QTableWidget, QTableWidgetItem,
    QToolBar, QTreeView,
)

from core import file_ops
from ui.new_item_dialog import NewItemDialog
from ui.rename_dialog import RenameDialog

_COL_NAME, _COL_TYPE, _COL_SIZE, _COL_MTIME = 0, 1, 2, 3
_ROLE_PATH = Qt.UserRole
_ROLE_ISDIR = Qt.UserRole + 1


def format_size(n: int) -> str:
    for unit in ("B", "KB", "MB", "GB", "TB"):
        if n < 1024 or unit == "TB":
            return f"{n:.1f} {unit}" if unit != "B" else f"{n} B"
        n /= 1024
    return f"{n} B"


class MainWindow(QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("文件管理工具")
        self.resize(900, 600)

        self.current_dir = Path.home().resolve()

        self._build_actions()
        self._build_menu()
        self._build_toolbar()
        self._build_body()
        self._build_statusbar()

        self._loading = False
        self._reload_table()

    # ---------- 菜单 / 工具栏 ----------
    def _build_actions(self):
        self.act_new_file = QAction("新建文件", self)
        self.act_new_file.triggered.connect(lambda: self.new_item("file"))
        self.act_new_dir = QAction("新建文件夹", self)
        self.act_new_dir.triggered.connect(lambda: self.new_item("dir"))
        self.act_rename = QAction("重命名", self)
        self.act_rename.setShortcut(QKeySequence(Qt.Key_F2))
        self.act_rename.triggered.connect(self.rename_selected)
        self.act_batch_rename = QAction("批量重命名", self)
        self.act_batch_rename.triggered.connect(self.open_batch_rename)
        self.act_refresh = QAction("刷新", self)
        self.act_refresh.setShortcut(QKeySequence(Qt.Key_F5))
        self.act_refresh.triggered.connect(self._reload_table)
        self.act_about = QAction("关于", self)
        self.act_about.triggered.connect(self._show_about)

    def _build_menu(self):
        bar = self.menuBar()
        m_file = bar.addMenu("文件(&F)")
        m_file.addAction(self.act_new_file)
        m_file.addAction(self.act_new_dir)
        m_file.addSeparator()
        m_file.addAction(self.act_refresh)
        m_file.addSeparator()
        act_quit = QAction("退出", self)
        act_quit.triggered.connect(self.close)
        m_file.addAction(act_quit)

        m_edit = bar.addMenu("编辑(&E)")
        m_edit.addAction(self.act_rename)
        m_edit.addAction(self.act_batch_rename)

        m_tools = bar.addMenu("工具(&T)")
        m_tools.addAction(self.act_refresh)

        m_help = bar.addMenu("帮助(&H)")
        m_help.addAction(self.act_about)

    def _build_toolbar(self):
        tb = QToolBar("工具栏", self)
        tb.setMovable(False)
        for act in (self.act_new_file, self.act_new_dir,
                    self.act_rename, self.act_batch_rename, self.act_refresh):
            tb.addAction(act)
        self.addToolBar(tb)

    # ---------- 主体 ----------
    def _build_body(self):
        splitter = QSplitter(Qt.Horizontal, self)

        # 左侧目录树：显示整盘（C: / D: ...）
        self.fs_model = QFileSystemModel(self)
        self.fs_model.setRootPath("")  # 顶层即盘符
        self.tree = QTreeView(splitter)
        self.tree.setModel(self.fs_model)
        self.tree.setEditTriggers(QAbstractItemView.NoEditTriggers)
        self.tree.setHeaderHidden(False)
        self.tree.setUniformRowHeights(True)
        self.tree.selectionModel().currentChanged.connect(self._on_tree_selected)
        self.tree.setColumnWidth(0, 220)

        # 右侧文件列表
        self.table = QTableWidget(0, 4, splitter)
        self.table.setHorizontalHeaderLabels(["名称", "类型", "大小", "修改时间"])
        self.table.verticalHeader().setVisible(False)
        self.table.setAlternatingRowColors(True)
        self.table.setSelectionBehavior(QAbstractItemView.SelectRows)
        self.table.setSelectionMode(QAbstractItemView.ExtendedSelection)
        self.table.setEditTriggers(QAbstractItemView.NoEditTriggers)
        self.table.cellDoubleClicked.connect(self._on_cell_double_clicked)
        self.table.itemChanged.connect(self._on_item_changed)
        self.table.setContextMenuPolicy(Qt.CustomContextMenu)
        self.table.customContextMenuRequested.connect(self._show_context_menu)
        hdr = self.table.horizontalHeader()
        hdr.setSectionResizeMode(_COL_NAME, QHeaderView.Stretch)
        hdr.setSectionResizeMode(_COL_TYPE, QHeaderView.ResizeToContents)
        hdr.setSectionResizeMode(_COL_SIZE, QHeaderView.ResizeToContents)
        hdr.setSectionResizeMode(_COL_MTIME, QHeaderView.ResizeToContents)

        splitter.addWidget(self.tree)
        splitter.addWidget(self.table)
        splitter.setStretchFactor(0, 1)
        splitter.setStretchFactor(1, 3)
        self.setCentralWidget(splitter)

    def _build_statusbar(self):
        self.sb_path = "当前路径: "
        self.statusBar().showMessage("就绪")

    # ---------- 目录树回调 ----------
    def _on_tree_selected(self, current: QModelIndex, _old):
        if not current.isValid():
            return
        p = Path(self.fs_model.filePath(current))
        if p.is_dir():
            self.current_dir = p
            self._reload_table()

    def _reveal_in_tree(self, path: Path):
        parent = path.parent
        idx = self.fs_model.index(str(parent))
        while idx.isValid():
            self.tree.expand(idx)
            idx = idx.parent()
        self.tree.setCurrentIndex(self.fs_model.index(str(parent)))

    # ---------- 文件列表 ----------
    def _reload_table(self):
        self._loading = True
        self.table.setRowCount(0)
        dirs, files = file_ops.list_entries(self.current_dir)
        entries = [(d, True) for d in dirs] + [(f, False) for f in files]

        self.table.setRowCount(len(entries))
        for row, (p, is_dir) in enumerate(entries):
            try:
                st = p.stat()
            except OSError:
                st = None

            name_item = QTableWidgetItem(p.name)
            name_item.setData(_ROLE_PATH, str(p))
            name_item.setData(_ROLE_ISDIR, is_dir)
            name_item.setFlags(name_item.flags() | Qt.ItemIsEditable)
            self.table.setItem(row, _COL_NAME, name_item)

            type_text = "文件夹" if is_dir else (p.suffix.lstrip(".").upper() or "文件")
            self.table.setItem(row, _COL_TYPE, QTableWidgetItem(type_text))

            if not is_dir and st is not None:
                size_text = format_size(st.st_size)
            else:
                size_text = ""
            self.table.setItem(row, _COL_SIZE, QTableWidgetItem(size_text))

            if st is not None:
                mtime = datetime.fromtimestamp(st.st_mtime).strftime("%Y-%m-%d %H:%M")
            else:
                mtime = ""
            self.table.setItem(row, _COL_MTIME, QTableWidgetItem(mtime))

        self._loading = False
        path_text = self.current_dir
        n = len(entries)
        self.statusBar().showMessage(f"当前路径: {path_text}  ·  共 {n} 项")

    def _on_cell_double_clicked(self, row, col):
        item = self.table.item(row, _COL_NAME)
        if item is None:
            return
        p = Path(item.data(_ROLE_PATH))
        if item.data(_ROLE_ISDIR):
            if p.is_dir():  # 双击目录 → 进入
                self.current_dir = p
                self._reveal_in_tree(p)
                self._reload_table()
        else:  # 双击文件 → 开始改名
            self.table.editItem(item)

    def rename_selected(self):
        row = self.table.currentRow()
        if row < 0:
            return
        self.table.editItem(self.table.item(row, _COL_NAME))

    def _on_item_changed(self, item: QTableWidgetItem):
        if self._loading or item.column() != _COL_NAME:
            return
        old_path = Path(item.data(_ROLE_PATH))
        new_text = item.text().strip()
        if new_text == old_path.name:
            return
        if not new_text:
            self._reload_table()
            self.statusBar().showMessage("名称不能为空", 3000)
            return
        try:
            file_ops.rename_item(old_path, new_text)
        except file_ops.FsError as e:
            QMessageBox.warning(self, "重命名失败", str(e))
            self._reload_table()
            return
        item.setData(_ROLE_PATH, str(old_path.with_name(new_text)))
        self.statusBar().showMessage(f"已重命名: {old_path.name} → {new_text}", 3000)
        self._reload_table()

    # ---------- 右键菜单 ----------
    def _show_context_menu(self, pos):
        menu = QMenu(self)
        menu.addAction(self.act_new_file)
        menu.addAction(self.act_new_dir)
        menu.addSeparator()
        menu.addAction(self.act_rename)
        menu.addAction(self.act_batch_rename)
        menu.addSeparator()
        menu.addAction(self.act_refresh)
        menu.exec(self.table.viewport().mapToGlobal(pos))

    # ---------- 其它动作 ----------
    def new_item(self, kind: str):
        dlg = NewItemDialog(self.current_dir, kind, self)
        if dlg.exec() and dlg.created_path:
            self._reveal_in_tree(dlg.created_path)
            self._reload_table()
            self._select_row_by_name(dlg.created_path.name)
            self.statusBar().showMessage(
                f"已新建: {dlg.created_path.name}", 3000)

    def _select_row_by_name(self, name: str):
        for row in range(self.table.rowCount()):
            it = self.table.item(row, _COL_NAME)
            if it and it.text() == name:
                self.table.selectRow(row)
                return

    def open_batch_rename(self):
        dlg = RenameDialog(self.current_dir, self)
        if dlg.exec():
            self._reload_table()

    def _show_about(self):
        QMessageBox.about(self, "文件管理工具",
                          "文件管理工具\n\n新建文件/目录、单个/批量重命名。\n基于 PySide6。")