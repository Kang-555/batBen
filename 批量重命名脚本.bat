@echo off
setlocal enabledelayedexpansion

title 批量重命名脚本 v3.0

echo ==================================================
echo            批量重命名脚本 v3.0
echo ==================================================
echo 功能：批量重命名当前目录下的文件
echo 支持：前缀、替换、编号、前缀+编号+后缀、修改扩展名
echo ==================================================
echo.

set "sourceDir=%cd%"
set "fileFilter=*.*"
set "prefix="
set "suffix="
set "searchText="
set "replaceText="
set "startNum=1"
set "numDigits=3"
set "useNumbering=false"
set "recursive=false"
set "editExt=false"
set "oldExt="
set "newExt="

set /p "fileFilter=请输入文件过滤条件（例如 *.txt，默认 *.*）："
if "!fileFilter!"=="" set "fileFilter=*.*"

set "recursiveInput="
set /p "recursiveInput=是否递归处理子目录？(y/n，默认n)："
if /i "!recursiveInput!"=="y" set "recursive=true"

echo.
echo ====================== 操作模式选择 ======================
echo  1. 添加前缀
echo  2. 文本替换（或删除文字）
echo  3. 纯数字编号
echo  4. 自定义（前缀+编号+后缀）
echo  5. 批量修改文件扩展名
echo ==========================================================
set "mode="
set /p "mode=请输入模式编号(1-5)："
if "!mode!"=="" set "mode=4"

if "!mode!"=="1" (
    set /p "prefix=请输入前缀："
) else if "!mode!"=="2" (
    set /p "searchText=请输入要替换的文本："
    set /p "replaceText=请输入替换后的文本（留空表示删除）："
) else if "!mode!"=="3" (
    set "useNumbering=true"
    set /p "startNum=请输入起始编号（默认1）："
    if "!startNum!"=="" set "startNum=1"
    set /p "numDigits=请输入编号位数（默认3）："
    if "!numDigits!"=="" set "numDigits=3"
) else if "!mode!"=="4" (
    set "useNumbering=true"
    set /p "prefix=请输入前缀（可留空）："
    set /p "suffix=请输入后缀（可留空）："
    set /p "startNum=请输入起始编号（默认1）："
    if "!startNum!"=="" set "startNum=1"
    set /p "numDigits=请输入编号位数（默认3）："
    if "!numDigits!"=="" set "numDigits=3"
) else if "!mode!"=="5" (
    set /p "oldExt=请输入原扩展名（如 png，不带点）："
    set /p "newExt=请输入新扩展名（如 jpg，不带点）："
)

echo.
echo ==================================================
echo 即将执行以下操作：
echo 目录：!sourceDir!
echo 过滤：!fileFilter!
echo 递归：!recursive!
echo 模式：!mode!
if not "!prefix!"=="" echo 前缀：!prefix!
if not "!suffix!"=="" echo 后缀：!suffix!
if not "!searchText!"=="" echo 替换：!searchText! -^> !replaceText!
if "!useNumbering!"=="true" (
    echo 编号：从!startNum!开始，位数!numDigits!
)
if "!mode!"=="5" (
    echo 扩展名：.!oldExt! -^> .!newExt!
)
echo ==================================================

set "confirm="
set /p "confirm=确认执行预览？(y/n)："
if /i not "!confirm!"=="y" (
    echo 操作已取消
    pause > nul
    exit /b 0
)

echo.
echo 开始预览...
echo --------------------------------------------------

set "currentNum=%startNum%"
set "previewCount=0"
set "skipCount=0"

set "fileCmd=dir /b "!sourceDir!\!fileFilter!""
if "!recursive!"=="true" set "fileCmd=dir /b /s "!sourceDir!\!fileFilter!""

for /f "delims=" %%f in ('!fileCmd!') do (
    set "fullPath=%%f"
    set "fileName=%%~nf"
    set "fileExt=%%~xf"
    set "newName="
    
    if "!mode!"=="1" (
        set "newName=!prefix!!fileName!!fileExt!"
    ) else if "!mode!"=="2" (
        set "tempName=!fileName!"
        set "newName=!tempName:%searchText%=%replaceText%!!fileExt!"
    ) else if "!mode!"=="3" (
        set "numStr=0000000000!currentNum!"
        set "numStr=!numStr:~-%numDigits%!"
        set "newName=!numStr!!fileExt!"
        set /a currentNum+=1
    ) else if "!mode!"=="4" (
        set "numStr=0000000000!currentNum!"
        set "numStr=!numStr:~-%numDigits%!"
        set "newName=!prefix!!numStr!!suffix!!fileExt!"
        set /a currentNum+=1
    ) else if "!mode!"=="5" (
        if /i "!fileExt!"==".!oldExt!" (
            set "newName=!fileName!.!newExt!"
        ) else (
            echo [跳过] "!fileName!!fileExt!" - 扩展名不匹配
            set /a skipCount+=1
            continue
        )
    )
    
    if "!newName!"=="" (
        echo [跳过] "!fileName!!fileExt!" - 新名称为空
        set /a skipCount+=1
        continue
    )
    
    if "!newName!"=="!fileName!!fileExt!" (
        echo [跳过] "!fileName!!fileExt!" - 名称未变化
        set /a skipCount+=1
        continue
    )
    
    if exist "!sourceDir!\!newName!" (
        echo [跳过] "!fileName!!fileExt!" - 目标文件已存在
        set /a skipCount+=1
        continue
    )
    
    echo [预览] "!fileName!!fileExt!" -^> "!newName!"
    set /a previewCount+=1
)

echo --------------------------------------------------
echo ==================================================
echo 预览完成！
echo 可重命名：!previewCount! 个
echo 跳过：!skipCount! 个
echo ==================================================

if !previewCount! equ 0 (
    echo 没有需要重命名的文件
    pause > nul
    exit /b 0
)

echo.
set "executeConfirm="
set /p "executeConfirm=是否执行重命名？(y/n)："
if /i not "!executeConfirm!"=="y" (
    echo 操作已取消
    pause > nul
    exit /b 0
)

echo.
echo 开始执行重命名...
echo --------------------------------------------------

set "currentNum=%startNum%"
set "successCount=0"
set "failedCount=0"
set "skipCount=0"

for /f "delims=" %%f in ('!fileCmd!') do (
    set "fullPath=%%f"
    set "fileName=%%~nf"
    set "fileExt=%%~xf"
    set "newName="
    
    if "!mode!"=="1" (
        set "newName=!prefix!!fileName!!fileExt!"
    ) else if "!mode!"=="2" (
        set "tempName=!fileName!"
        set "newName=!tempName:%searchText%=%replaceText%!!fileExt!"
    ) else if "!mode!"=="3" (
        set "numStr=0000000000!currentNum!"
        set "numStr=!numStr:~-%numDigits%!"
        set "newName=!numStr!!fileExt!"
        set /a currentNum+=1
    ) else if "!mode!"=="4" (
        set "numStr=0000000000!currentNum!"
        set "numStr=!numStr:~-%numDigits%!"
        set "newName=!prefix!!numStr!!suffix!!fileExt!"
        set /a currentNum+=1
    ) else if "!mode!"=="5" (
        if /i "!fileExt!"==".!oldExt!" (
            set "newName=!fileName!.!newExt!"
        ) else (
            set /a skipCount+=1
            continue
        )
    )
    
    if "!newName!"=="" (
        set /a skipCount+=1
        continue
    )
    
    if "!newName!"=="!fileName!!fileExt!" (
        set /a skipCount+=1
        continue
    )
    
    if exist "!sourceDir!\!newName!" (
        set /a skipCount+=1
        continue
    )
    
    ren "!fullPath!" "!newName!"
    if !errorlevel! equ 0 (
        echo [成功] "!fileName!!fileExt!" -^> "!newName!"
        set /a successCount+=1
    ) else (
        echo [失败] "!fileName!!fileExt!" -^> "!newName!"
        set /a failedCount+=1
    )
)

echo --------------------------------------------------
echo ==================================================
echo 重命名完成！
echo 成功：!successCount! 个
echo 失败：!failedCount! 个
echo 跳过：!skipCount! 个
echo ==================================================

pause > nul
endlocal