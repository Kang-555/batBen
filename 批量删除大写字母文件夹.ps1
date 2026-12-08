# 批量删除大写字母文件夹工具（由 .bat 版本转换而来）
# 目标：删除当前目录下所有以 A-Z 单个大写字母命名的文件夹

Write-Host "=================================================="
Write-Host "批量删除大写字母文件夹工具"
Write-Host "目标：删除当前目录下所有以A-Z单个大写字母命名的文件夹"
Write-Host "=================================================="

# 检测并列出符合条件的文件夹（A-Z 单大写字母命名的目录）
$targets = [System.Collections.Generic.List[string]]::new()
Write-Host ""
Write-Host "检测到的目标文件夹："
Write-Host "--------------------------------------------------"
foreach ($code in 65..90) {
    $letter = [char]$code
    if (Test-Path -LiteralPath $letter -PathType Container) {
        Write-Host $letter
        $targets.Add($letter)
    }
}

# 无目标时退出
$found = $targets.Count
if ($found -eq 0) {
    Write-Host "--------------------------------------------------"
    Write-Host "未发现符合条件的文件夹"
    Write-Host "=================================================="
    Write-Host "按任意键退出..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 0
}

# 确认删除
Write-Host "--------------------------------------------------"
$confirm = Read-Host "共 $found 个文件夹，确认删除？（输入y执行）："
if ($confirm -notmatch "^y") {
    Write-Host "操作已取消"
    Write-Host "=================================================="
    Write-Host "按任意键退出..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 0
}

# 执行删除
Write-Host ""
Write-Host "正在删除..."
Write-Host "--------------------------------------------------"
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

Write-Host "--------------------------------------------------"
Write-Host "=================================================="
Write-Host "删除完成！"
Write-Host "成功删除：$success 个"
Write-Host "总目标数量：$found 个"
Write-Host "=================================================="

Write-Host "按任意键退出..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")