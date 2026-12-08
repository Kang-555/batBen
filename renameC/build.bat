@echo off
rem Build rename.cpp with MSYS2 MinGW-w64 g++
rem If MSYS2 is NOT installed at D:\devSoftware\msys64, edit the PATH line below.
set PATH=D:\devSoftware\msys64\mingw64\bin;%PATH%

g++ -std=c++17 -O2 -static rename.cpp -o rename.exe

if errorlevel 1 (
  echo.
  echo Build FAILED.
  echo - Is MSYS2 installed at C:\msys64? If not, edit the PATH line above.
  echo - Does "g++ --version" work in an MSYS2 terminal?
  echo - If g++ is missing, install it in MSYS2:
  echo      pacman -S mingw-w64-x86_64-gcc
  pause
  exit /b 1
)

echo.
echo Build OK: %cd%\rename.exe
echo Try it: rename.exe --help
pause