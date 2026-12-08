# 文件批量处理工具集（一体化版）
# 整合：1.快速创建A-Z / 2.批量重命名 / 3.删除大写字母文件夹 / 4.删除空文件夹

$Host.UI.RawUI.WindowTitle = "文件批量处理工具集 v1.0"

function Show-Header {
    param([string]$Title)
    Write-Host ("=" * 50)
    Write-Host ("  " + $Title)
    Write-Host ("=" * 50)
}

function Wait-Key {
    Write-Host ""
    Write-Host "按任意键继续..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

# ==================== 功能1：快速创建大写字母文件夹/文件 ====================
function Invoke-CreateLetters {
    Show-Header "快速创建大写字母文件夹/文件工具"
    Write-Host "功能：直接创建A-Z共26个大写字母命名的文件夹或文件"
    Write-Host ""

    $total = 26
    Write-Host "请选择模式："
    Write-Host "  [1] 创建文件夹（A-Z）"
    Write-Host "  [2] 创建文件（A-Z）"
    $mode = Read-Host "请输入 1 或 2 后回车"

    if ($mode -eq "1") {
        $kind = "文件夹"
    } elseif ($mode -eq "2") {
        $kind = "文件"
    } else {
        Write-Host "输入无效，操作已取消"
        return
    }

    $confirm = Read-Host "即将创建 $total 个大写字母$kind（A-Z），是否继续？（输入 y 确认）"
    if ($confirm -ne "y" -and $confirm -ne "Y") {
        Write-Host "操作已取消"
        return
    }

    Write-Host ""
    Write-Host "开始创建$kind..."
    Write-Host ("-" * 50)

    $success = 0
    $failed = 0

    foreach ($code in 65..90) {
        $letter = [char]$code

        if ($mode -eq "1") {
            if (-not (Test-Path -LiteralPath $letter -PathType Container)) {
                try {
                    New-Item -ItemType Directory -Path $letter -ErrorAction Stop | Out-Null
                    Write-Host "成功：创建文件夹 `"$letter`""
                    $success++
                } catch {
                    Write-Host "失败：无法创建文件夹 `"$letter`""
                    $failed++
                }
            } else {
                Write-Host "跳过：文件夹 `"$letter`" 已存在"
                $failed++
            }
        } else {
            $fileName = "$letter.txt"
            if (-not (Test-Path -LiteralPath $fileName -PathType Leaf)) {
                try {
                    New-Item -ItemType File -Path $fileName -ErrorAction Stop | Out-Null
                    Write-Host "成功：创建文件 `"$fileName`""
                    $success++
                } catch {
                    Write-Host "失败：无法创建文件 `"$fileName`""
                    $failed++
                }
            } else {
                Write-Host "跳过：文件 `"$fileName`" 已存在"
                $failed++
            }
        }
    }

    Write-Host ("-" * 50)
    Write-Host ("=" * 50)
    Write-Host "创建完成！"
    Write-Host "成功创建：$success 个"
    Write-Host "跳过/失败：$failed 个"
    Write-Host "总计划创建：$total 个"
    Write-Host ("=" * 50)
}

# ==================== 功能2：批量重命名脚本 ====================
function Invoke-Rename {
    Show-Header "批量重命名脚本 v3.0"
    Write-Host "功能：批量重命名当前目录下的文件"
    Write-Host "支持：前缀、替换、编号、前缀+编号+后缀、修改扩展名"
    Write-Host ""

    $sourceDir = (Get-Location).Path

    $fileFilter = Read-Host "请输入文件过滤条件（例如 *.txt，默认 *.*）："
    if ([string]::IsNullOrWhiteSpace($fileFilter)) { $fileFilter = "*.*" }

    $recursiveInput = Read-Host "是否递归处理子目录？(y/n，默认n)："
    $recursive = $recursiveInput -match "^y"

    Write-Host ""
    Write-Host "====================== 操作模式选择 ======================"
    Write-Host " 1. 添加前缀"
    Write-Host " 2. 文本替换（或删除文字）"
    Write-Host " 3. 纯数字编号"
    Write-Host " 4. 自定义（前缀+编号+后缀）"
    Write-Host " 5. 批量修改文件扩展名"
    Write-Host "=========================================================="

    $mode = Read-Host "请输入模式编号(1-5)："
    if ([string]::IsNullOrWhiteSpace($mode)) { $mode = "4" }

    $prefix = ""
    $suffix = ""
    $searchText = ""
    $replaceText = ""
    $startNum = 1
    $numDigits = 3
    $oldExt = ""
    $newExt = ""
    $useNumbering = $false

    switch ($mode) {
        "1" { $prefix = Read-Host "请输入前缀：" }
        "2" {
            $searchText = Read-Host "请输入要替换的文本："
            $replaceText = Read-Host "请输入替换后的文本（留空表示删除）："
        }
        "3" {
            $useNumbering = $true
            $inputStr = Read-Host "请输入起始编号（默认1）："
            if ([string]::IsNullOrWhiteSpace($inputStr)) { $startNum = 1 } else { $startNum = [int]$inputStr }
            $inputStr = Read-Host "请输入编号位数（默认3）："
            if ([string]::IsNullOrWhiteSpace($inputStr)) { $numDigits = 3 } else { $numDigits = [int]$inputStr }
        }
        "4" {
            $useNumbering = $true
            $prefix = Read-Host "请输入前缀（可留空）："
            $suffix = Read-Host "请输入后缀（可留空）："
            $inputStr = Read-Host "请输入起始编号（默认1）："
            if ([string]::IsNullOrWhiteSpace($inputStr)) { $startNum = 1 } else { $startNum = [int]$inputStr }
            $inputStr = Read-Host "请输入编号位数（默认3）："
            if ([string]::IsNullOrWhiteSpace($inputStr)) { $numDigits = 3 } else { $numDigits = [int]$inputStr }
        }
        "5" {
            $oldExt = (Read-Host "请输入原扩展名（如 png）：").TrimStart(".")
            $newExt = (Read-Host "请输入新扩展名（如 jpg）：").TrimStart(".")
        }
    }

    Write-Host ""
    Write-Host "=================================================="
    Write-Host "即将执行以下操作："
    Write-Host "目录：$sourceDir"
    Write-Host "过滤：$fileFilter"
    Write-Host "递归：$recursive"
    Write-Host "模式：$mode"
    if ($prefix -ne "") { Write-Host "前缀：$prefix" }
    if ($suffix -ne "") { Write-Host "后缀：$suffix" }
    if ($searchText -ne "") { Write-Host "替换：$searchText -> $replaceText" }
    if ($useNumbering) { Write-Host "编号：从 $startNum 开始，位数 $numDigits" }
    if ($mode -eq "5") { Write-Host "扩展名：.$oldExt -> .$newExt" }
    Write-Host "=================================================="

    $confirm = Read-Host "确认执行预览？(y/n)："
    if ($confirm -notmatch "^y") {
        Write-Host "操作已取消"
        return
    }

    function Get-NewName {
        param(
            [System.IO.FileSystemInfo]$item,
            [ref]$counter
        )
        $fileName = $item.BaseName
        $fileExt = $item.Extension
        $newName = ""

        switch ($mode) {
            "1" { $newName = $prefix + $fileName + $fileExt }
            "2" {
                $replacement = $replaceText.Replace('$', '$$')
                $newName = ($fileName -replace [regex]::Escape($searchText), $replacement) + $fileExt
            }
            "3" {
                $numStr = ([int]$counter.Value).ToString("D$numDigits")
                $newName = $numStr + $fileExt
                $counter.Value++
            }
            "4" {
                $numStr = ([int]$counter.Value).ToString("D$numDigits")
                $newName = $prefix + $numStr + $suffix + $fileExt
                $counter.Value++
            }
            "5" {
                if ($fileExt.TrimStart(".") -eq $oldExt) {
                    $newName = $fileName + "." + $newExt
                }
            }
        }

        if ([string]::IsNullOrEmpty($newName)) { return "" }
        return $newName
    }

    Write-Host ""
    Write-Host "开始预览..."
    Write-Host ("-" * 50)

    $currentNum = [int]$startNum
    $previewCount = 0
    $skipCount = 0
    $planned = @()

    $listParams = @{ LiteralPath = $sourceDir; Filter = $fileFilter }
    if ($recursive) { $listParams.Recurse = $true }
    $items = @(Get-ChildItem @listParams)

    foreach ($item in $items) {
        $newName = Get-NewName -item $item -counter ([ref]$currentNum)
        $oldShow = $item.Name

        if ($newName -eq "") {
            Write-Host "[跳过] `"$oldShow`" - 新名称为空"
            $skipCount++
            continue
        }
        if ($newName -eq $oldShow) {
            Write-Host "[跳过] `"$oldShow`" - 名称未变化"
            $skipCount++
            continue
        }
        if (Test-Path -LiteralPath (Join-Path $item.DirectoryName $newName)) {
            Write-Host "[跳过] `"$oldShow`" - 目标文件已存在"
            $skipCount++
            continue
        }
        Write-Host "[预览] `"$oldShow`" -> `"$newName`""
        $previewCount++
        $planned += [pscustomobject]@{ Item = $item; NewName = $newName }
    }

    Write-Host ("-" * 50)
    Write-Host ("=" * 50)
    Write-Host "预览完成！"
    Write-Host "可重命名：$previewCount 个"
    Write-Host "跳过：$skipCount 个"
    Write-Host ("=" * 50)

    if ($previewCount -eq 0) {
        Write-Host "没有需要重命名的文件"
        return
    }

    Write-Host ""
    $executeConfirm = Read-Host "是否执行重命名？(y/n)："
    if ($executeConfirm -notmatch "^y") {
        Write-Host "操作已取消"
        return
    }

    Write-Host ""
    Write-Host "开始执行重命名..."
    Write-Host ("-" * 50)

    $successCount = 0
    $failedCount = 0
    $skipCount = 0

    foreach ($plan in $planned) {
        $item = $plan.Item
        $newName = $plan.NewName
        $oldShow = $item.Name

        if (Test-Path -LiteralPath (Join-Path $item.DirectoryName $newName)) {
            $skipCount++
            continue
        }
        try {
            Rename-Item -LiteralPath $item.FullName -NewName $newName -ErrorAction Stop
            Write-Host "[成功] `"$oldShow`" -> `"$newName`""
            $successCount++
        } catch {
            Write-Host "[失败] `"$oldShow`" -> `"$newName`""
            $failedCount++
        }
    }

    Write-Host ("-" * 50)
    Write-Host ("=" * 50)
    Write-Host "重命名完成！"
    Write-Host "成功：$successCount 个"
    Write-Host "失败：$failedCount 个"
    Write-Host "跳过：$skipCount 个"
    Write-Host ("=" * 50)
}

# ==================== 功能3：批量删除大写字母文件夹 ====================
function Invoke-DeleteLetters {
    Show-Header "批量删除大写字母文件夹工具"
    Write-Host "目标：删除当前目录下所有以A-Z单个大写字母命名的文件夹"
    Write-Host ("=" * 50)

    $targets = [System.Collections.Generic.List[string]]::new()
    Write-Host ""
    Write-Host "检测到的目标文件夹："
    Write-Host ("-" * 50)
    foreach ($code in 65..90) {
        $letter = [char]$code
        if (Test-Path -LiteralPath $letter -PathType Container) {
            Write-Host "  $letter"
            $targets.Add($letter)
        }
    }

    $found = $targets.Count
    if ($found -eq 0) {
        Write-Host ("-" * 50)
        Write-Host "未发现符合条件的文件夹"
        Write-Host ("=" * 50)
        return
    }

    Write-Host ("-" * 50)
    $confirm = Read-Host "共 $found 个文件夹，确认删除？（输入y执行）："
    if ($confirm -notmatch "^y") {
        Write-Host "操作已取消"
        Write-Host ("=" * 50)
        return
    }

    Write-Host ""
    Write-Host "正在删除..."
    Write-Host ("-" * 50)
    $success = 0

    foreach ($letter in $targets) {
        try {
            Remove-Item -LiteralPath $letter -Recurse -Force -ErrorAction Stop
            if (-not (Test-Path -LiteralPath $letter)) {
                Write-Host "已删除：$letter"
                $success++
            } else {
                Write-Host "失败：$letter（可能被占用）"
            }
        } catch {
            Write-Host "失败：$letter（可能被占用）"
        }
    }

    Write-Host ("-" * 50)
    Write-Host ("=" * 50)
    Write-Host "删除完成！"
    Write-Host "成功删除：$success 个"
    Write-Host "总目标数量：$found 个"
    Write-Host ("=" * 50)
}

# ==================== 功能4：批量删除当前目录空文件夹 ====================
function Invoke-DeleteEmpty {
    Show-Header "简易删除空文件夹工具（带完整预览）"
    Write-Host "规则：当前目录下的一级文件夹，内部有任何内容则不删，空则删除"
    Write-Host ("=" * 50)

    $emptyList = [System.Collections.Generic.List[System.IO.DirectoryInfo]]::new()
    $foundEmpty = 0

    Write-Host ""
    Write-Host "【所有一级文件夹状态预览】"
    Write-Host ("-" * 50)
    foreach ($dir in @(Get-ChildItem -Directory)) {
        $isEmpty = @(Get-ChildItem -LiteralPath $dir.FullName -Force).Count -eq 0
        if ($isEmpty) {
            Write-Host "[待删除] $($dir.Name)"
            $emptyList.Add($dir)
            $foundEmpty++
        } else {
            Write-Host "[不删除] $($dir.Name)"
        }
    }

    if ($foundEmpty -eq 0) {
        Write-Host ("-" * 50)
        Write-Host "未发现可删除的空文件夹"
        Write-Host ("=" * 50)
        return
    }

    Write-Host ("-" * 50)
    $confirm = Read-Host "共发现 $foundEmpty 个空文件夹，是否删除？（输入y确认）："
    if ($confirm -notmatch "^y") {
        Write-Host "操作已取消"
        Write-Host ("=" * 50)
        return
    }

    Write-Host ""
    Write-Host "开始删除..."
    Write-Host ("-" * 50)
    $deleted = 0

    foreach ($dir in $emptyList) {
        if (@(Get-ChildItem -LiteralPath $dir.FullName -Force).Count -eq 0) {
            try {
                Remove-Item -LiteralPath $dir.FullName -Force -ErrorAction Stop
                if (-not (Test-Path -LiteralPath $dir.FullName)) {
                    Write-Host "已删除：$($dir.Name)"
                    $deleted++
                } else {
                    Write-Host "失败：$($dir.Name)（可能被占用）"
                }
            } catch {
                Write-Host "失败：$($dir.Name)（可能被占用）"
            }
        } else {
            Write-Host "跳过：$($dir.Name) 已变为非空文件夹"
        }
    }

    Write-Host ("=" * 50)
    Write-Host "处理完成，共删除 $deleted 个空文件夹"
    Write-Host ("=" * 50)
}

# ==================== 主菜单 ====================
while ($true) {
    Clear-Host
    $Host.UI.RawUI.WindowTitle = "文件批量处理工具集 v1.0 - 主菜单"
    Write-Host ("=" * 50)
    Write-Host " 文件批量处理工具集 v1.0"
    Write-Host ("=" * 50)
    Write-Host "  [1] 快速创建A-Z大写字母文件夹/文件"
    Write-Host "  [2] 批量重命名脚本（前缀/替换/编号/改扩展名）"
    Write-Host "  [3] 批量删除当前目录大写字母文件夹"
    Write-Host "  [4] 批量删除当前目录空文件夹"
    Write-Host "  [0] 退出"
    Write-Host ("=" * 50)
    $choice = Read-Host "请选择功能编号"

    switch ($choice) {
        "1" { Invoke-CreateLetters }
        "2" { Invoke-Rename }
        "3" { Invoke-DeleteLetters }
        "4" { Invoke-DeleteEmpty }
        "0" { Write-Host "再见！"; break }
        default { Write-Host "输入无效，请重新选择" }
    }
    Wait-Key
}