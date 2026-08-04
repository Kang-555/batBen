@echo off
chcp 936 > nul 2>&1

echo ==================================================
echo 批量删除大写字母文件夹工具
echo 目标：删除当前目录下所有以A-Z单个大写字母命名的文件夹
echo ==================================================

:: 定义A-Z字母范围
set "letters=ABCDEFGHIJKLMNOPQRSTUVWXYZ"
set "found=0"

:: 检测并列出符合条件的文件夹
echo.
echo 检测到的目标文件夹：
echo --------------------------------------------------
setlocal enabledelayedexpansion
for /l %%i in (0,1,25) do (
    set "letter=!letters:~%%i,1!"
    if exist "!letter!" (
        if exist "!letter!\*" (  :: 确保是文件夹
            echo !letter!
            set /a found+=1
        )
    )
)
endlocal & set "found=%found%"

:: 无目标时退出
if %found% equ 0 (
    echo --------------------------------------------------
    echo 未发现符合条件的文件夹
    echo ==================================================
    pause > nul
    exit /b 0
)

:: 确认删除
echo --------------------------------------------------
set /p "confirm=共 %found% 个文件夹，确认删除？（输入y执行）："
if /i not "%confirm%"=="y" (
    echo 操作已取消
    pause > nul
    exit /b 0
)

:: 执行删除
echo.
echo 正在删除...
echo --------------------------------------------------
setlocal enabledelayedexpansion
set "success=0"

for /l %%i in (0,1,25) do (
    set "letter=!letters:~%%i,1!"
    if exist "!letter!\*" (
        rmdir /s /q "!letter!" >nul 2>&1
        if not exist "!letter!" (
            echo 已删除：!letter!
            set /a success+=1
        ) else (
            echo 失败：!letter!（可能被占用）
        )
    )
)

endlocal & set "success=%success%"

:: 结果统计
echo --------------------------------------------------
echo ==================================================
echo 删除完成！
echo 成功删除：%success% 个
echo 总目标数量：%found% 个
echo ==================================================
pause > nul