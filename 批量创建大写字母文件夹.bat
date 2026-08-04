@echo off
chcp 936 > nul 2>&1

echo ==================================================
echo 快速创建大写字母文件夹工具
echo 功能：直接创建A-Z共26个大写字母命名的文件夹
echo ==================================================

:: 定义A-Z的ASCII码范围（65-90）
set "start=65"
set "end=90"
set "total=26"

:: 直接确认
echo.
set /p "confirm=即将创建 %total% 个大写字母文件夹（A-Z），是否继续？（输入y确认）："
if /i not "%confirm%"=="y" (
    echo 操作已取消
    echo ==================================================
    pause > nul
    exit /b 0
)

:: 执行创建
echo.
echo 开始创建...
echo --------------------------------------------------
setlocal enabledelayedexpansion
set "success=0"
set "failed=0"

for /l %%i in (%start%,1,%end%) do (
    :: 将ASCII码转换为对应的大写字母
    for /f "delims=" %%a in ('powershell -command "[char]%%i"') do set "letter=%%a"
    
    if not exist "!letter!" (
        mkdir "!letter!" >nul 2>&1
        if exist "!letter!" (
            echo 成功：创建 "!letter!"
            set /a success+=1
        ) else (
            echo 失败：无法创建 "!letter!"
            set /a failed+=1
        )
    ) else (
        echo 跳过："!letter!" 已存在
        set /a failed+=1
    )
)

endlocal & set "success=%success%" & set "failed=%failed%"

:: 显示结果
echo --------------------------------------------------
echo ==================================================
echo 创建完成！
echo 成功创建：%success% 个
echo 跳过/失败：%failed% 个
echo 总计划创建：%total% 个
echo ==================================================
pause > nul