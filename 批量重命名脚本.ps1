# 批量重命名脚本 v3.0（由 .bat 版本转换而来）

$Host.UI.RawUI.WindowTitle = "批量重命名脚本 v3.0"

Write-Host "=================================================="
Write-Host "            批量重命名脚本 v3.0"
Write-Host "=================================================="
Write-Host "功能：批量重命名当前目录下的文件"
Write-Host "支持：前缀、替换、编号、前缀+编号+后缀、修改扩展名"
Write-Host "=================================================="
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
    "1" {
        $prefix = Read-Host "请输入前缀："
    }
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
    Write-Host "按任意键退出..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 0
}

# 计算新文件名（保留 bat 中前缀/替换/编号/扩展名逻辑）
# 返回新文件名；无法生成有效名称时返回空字符串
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
Write-Host "--------------------------------------------------"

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

Write-Host "--------------------------------------------------"
Write-Host "=================================================="
Write-Host "预览完成！"
Write-Host "可重命名：$previewCount 个"
Write-Host "跳过：$skipCount 个"
Write-Host "=================================================="

if ($previewCount -eq 0) {
    Write-Host "没有需要重命名的文件"
    Write-Host "按任意键退出..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 0
}

Write-Host ""
$executeConfirm = Read-Host "是否执行重命名？(y/n)："
if ($executeConfirm -notmatch "^y") {
    Write-Host "操作已取消"
    Write-Host "按任意键退出..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 0
}

Write-Host ""
Write-Host "开始执行重命名..."
Write-Host "--------------------------------------------------"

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

Write-Host "--------------------------------------------------"
Write-Host "=================================================="
Write-Host "重命名完成！"
Write-Host "成功：$successCount 个"
Write-Host "失败：$failedCount 个"
Write-Host "跳过：$skipCount 个"
Write-Host "=================================================="

Write-Host "按任意键退出..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")