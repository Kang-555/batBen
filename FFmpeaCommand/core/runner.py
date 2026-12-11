"""QProcess 封装：执行外部程序并转发输出。"""
from PySide6 import QtCore


def decode(data: bytes) -> str:
    for enc in ("utf-8", "gbk"):
        try:
            return data.decode(enc)
        except UnicodeDecodeError:
            pass
    return data.decode("utf-8", errors="replace")


class FfmpegRunner(QtCore.QObject):
    """把 QProcess 包成信号接口，UI 只连信号、不碰进程细节。"""

    output = QtCore.Signal(str)
    error = QtCore.Signal(str)
    finished = QtCore.Signal(int)

    def __init__(self, parent=None):
        super().__init__(parent)
        self._process = QtCore.QProcess(self)
        self._process.readyReadStandardOutput.connect(self._on_stdout)
        self._process.readyReadStandardError.connect(self._on_stderr)
        self._process.finished.connect(self._on_finished)
        self._process.errorOccurred.connect(self._on_error)

    def is_running(self) -> bool:
        return self._process.state() != QtCore.QProcess.ProcessState.NotRunning

    def start(self, program: str, args: list[str]):
        self._process.start(program, args)

    def _on_stdout(self):
        self.output.emit(decode(self._process.readAllStandardOutput().data()))

    def _on_stderr(self):
        self.output.emit(decode(self._process.readAllStandardError().data()))

    def _on_finished(self, exit_code, exit_status):
        self.finished.emit(exit_code)

    def _on_error(self, error):
        self.error.emit(str(error))
