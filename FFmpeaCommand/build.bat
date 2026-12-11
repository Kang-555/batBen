@echo off
cd /d "%~dp0"

echo === Cleaning old build ===
if exist build rmdir /s /q build
if exist dist rmdir /s /q dist
if exist FFmpeaCommand.spec del /q FFmpeaCommand.spec

echo === Building (onedir + windowed) ===
pyinstaller --noconfirm --windowed --name FFmpeaCommand ^
  --add-data "bin\ffmpeg.exe;." ^
  --add-data "bin\ffprobe.exe;." ^
  --hidden-import PySide6.QtCore ^
  --hidden-import PySide6.QtWidgets ^
  main.py

echo.
echo === Done ===
echo Output: dist\FFmpeaCommand\
echo Run: dist\FFmpeaCommand\FFmpeaCommand.exe
pause
