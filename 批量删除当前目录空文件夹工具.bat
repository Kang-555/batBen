@echo off
chcp 936 > nul 2>&1

echo ==================================================
echo 简易删除空文件夹工具（带完整预览）
echo 规则：当前目录下的一级文件夹，内部有任何内容则不删，空则删除
echo ==================================================

setlocal enabledelayedexpansion
set "found_empty=0"
set "empty_list="

:: 第一阶段：预览所有一级文件夹状态
echo.
echo 【所有一级文件夹状态预览】
echo --------------------------------------------------
for /d %%f in (*) do (
    :: 检查文件夹是否为空
    dir /a /b "%%f" | findstr . >nul 2>&1
    if !errorlevel! equ 1 (
        :: 空文件夹（将要删除）
        echo [待删除] %%f
        set "empty_list=!empty_list! "%%f""
        set /a found_empty+=1
    ) else (
        :: 非空文件夹（不删除）
        echo [不删除] %%f
    )
)

:: 没有空文件夹时直接退出
if !found_empty! equ 0 (
    echo --------------------------------------------------
    echo 未发现可删除的空文件夹
    echo ==================================================
    pause > nul
    exit /b 0
)

:: 确认删除
echo --------------------------------------------------
set /p "confirm=共发现 %found_empty% 个空文件夹，是否删除？（输入y确认）："
if /i not "!confirm!"=="y" (
    echo 操作已取消
    echo ==================================================
    pause > nul
    exit /b 0
)

:: 第二阶段：执行删除（保留原有的可靠删除逻辑）
echo.
echo 开始删除...
echo --------------------------------------------------
set "deleted=0"

for %%f in (!empty_list!) do (
    :: 再次检查是否为空（防止预览后状态变化）
    dir /a /b "%%f" | findstr . >nul 2>&1
    if !errorlevel! equ 1 (
        rmdir "%%f" >nul 2>&1
        if not exist "%%f" (
            echo 已删除：%%f
            set /a deleted+=1
        ) else (
            echo 失败：%%f（可能被占用）
        )
    ) else (
        echo 跳过：%%f 已变为非空文件夹
    )
)

endlocal & set "deleted=%deleted%"

echo ==================================================
echo 处理完成，共删除 %deleted% 个空文件夹
echo ==================================================
pause > nul