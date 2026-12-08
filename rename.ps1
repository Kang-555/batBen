# 快速创建大写字母文件夹/文件工具
Write-Host "=================================================="
Write-Host "快速创建大写字母文件夹/文件工具"
Write-Host "功能：直接创建A-Z共26个大写字母命名的文件夹或文件"
Write-Host "=================================================="

$total = 26

Write-Host ""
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
    exit 0
}

$confirm = Read-Host "即将创建 $total 个大写字母$kind（A-Z），是否继续？（输入 y 确认）"
if ($confirm -ne "y" -and $confirm -ne "Y") {
    Write-Host "操作已取消"
    exit 0
}

Write-Host ""
Write-Host "开始创建$kind..."
Write-Host "--------------------------------------------------"

$success = 0
$failed = 0

foreach ($code in 65..90) {
    $letter = [char]$code

    if ($mode -eq "1") {
        # 创建文件夹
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
        # 创建文件，扩展名默认 .txt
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

Write-Host "--------------------------------------------------"
Write-Host "=================================================="
Write-Host "创建完成！"
Write-Host "成功创建：$success 个"
Write-Host "跳过/失败：$failed 个"
Write-Host "总计划创建：$total 个"
Write-Host "=================================================="

# 等待按键后退出（类似 pause）
Write-Host "按任意键退出..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")