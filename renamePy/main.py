"""main.py —— 程序入口：创建 QApplication、打开主窗口。"""
import os
import sys

from PySide6.QtGui import QIcon
from PySide6.QtWidgets import QApplication

from core.paths import resource_path
from ui.main_window import MainWindow

APP_ID = "com.filetool.RenameFile"


def _set_app_user_model_id():
    # Windows 任务栏按 AppUserModelID 区分进程。ctypes 依赖 ffi.dll，
    # 打包后可能缺失，设置失败只是退化为默认图标，不影响运行。
    try:
        import ctypes

        ctypes.windll.shell32.SetCurrentProcessExplicitAppUserModelID(APP_ID)
    except Exception:
        pass


def main():
    _set_app_user_model_id()

    app = QApplication(sys.argv)
    app.setApplicationName("文件管理工具")
    icon = os.path.join(resource_path("resources"), "icon.ico")
    if os.path.exists(icon):
        app.setWindowIcon(QIcon(icon))
    win = MainWindow()
    win.show()
    sys.exit(app.exec())


if __name__ == "__main__":
    main()