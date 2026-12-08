# 简易删除空文件夹工具（带完整预览）（由 .bat 版本转换而来）
# 规则：当前目录下的一级文件夹，内部有任何内容则不删，空则删除

Write-Host "=================================================="
Write-Host "简易删除空文件夹工具（带完整预览）"
Write-Host "规则：当前目录下的一级文件夹，内部有任何内容则不删，空则删除"
Write-Host "=================================================="

$emptyList = [System.Collections.Generic.List[System.IO.DirectoryInfo]]::new()
$foundEmpty = 0

# 第一阶段：预览所有一级文件夹状态
Write-Host ""
Write-Host "【所有一级文件夹状态预览】"
Write-Host "--------------------------------------------------"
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

# 没有空文件夹时直接退出
if ($foundEmpty -eq 0) {
    Write-Host "--------------------------------------------------"
    Write-Host "未发现可删除的空文件夹"
    Write-Host "=================================================="
    Write-Host "按任意键退出..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 0
}

# 确认删除
Write-Host "--------------------------------------------------"
$confirm = Read-Host "共发现 $foundEmpty 个空文件夹，是否删除？（输入y确认）："
if ($confirm -notmatch "^y") {
    Write-Host "操作已取消"
    Write-Host "=================================================="
    Write-Host "按任意键退出..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 0
}

# 第二阶段：执行删除（再次检查是否为空，防止预览后状态变化）
Write-Host ""
Write-Host "开始删除..."
Write-Host "--------------------------------------------------"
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

Write-Host "=================================================="
Write-Host "处理完成，共删除 $deleted 个空文件夹"
Write-Host "=================================================="

Write-Host "按任意键退出..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")