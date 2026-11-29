# 一键把测试记录推到 GitHub
# 前提：已在 GitHub 网页上创建空仓库 LabFlow-Test-Records（不要勾 README）
# 用法：
#   powershell -ExecutionPolicy Bypass -File .\push-to-github.ps1

param(
    [string]$User = "Lucas-JIN-cloud",
    [string]$Repo = "LabFlow-Test-Records"
)

$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $here

if (-not (Test-Path ".git")) { throw "当前目录不是 git 仓库：$here" }

$remoteUrl = "https://github.com/$User/$Repo.git"
Write-Host "目标仓库：$remoteUrl" -ForegroundColor Cyan
Write-Host "如果仓库还没创建，先去 https://github.com/new 建一个空的 $Repo（不要勾 README）`n" -ForegroundColor Yellow

$token = Read-Host "粘贴 GitHub Personal Access Token（输入时不显示）" -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($token)
try {
    $plain = [Runtime.InteropServices.Marshal]::PtrToStringAuto($ptr)
} finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
}
$plain = $plain.Trim()
if ([string]::IsNullOrWhiteSpace($plain)) { throw "没有输入 token（粘贴后按一次回车）" }

$pushUrl = "https://$($User):$($plain)@github.com/$User/$Repo.git"

# 配置 remote：已存在就改地址，不存在就新增（不要用 git remote remove，仓库没有 origin 时会报错中断）
$remotes = @(& git remote 2>$null)
if ($remotes -contains "origin") {
    & git remote set-url origin $remoteUrl
    Write-Host "已更新 remote origin" -ForegroundColor DarkGray
} else {
    & git remote add origin $remoteUrl
    Write-Host "已添加 remote origin" -ForegroundColor DarkGray
}
& git branch -M main
if ($LASTEXITCODE -ne 0) { throw "切换 main 分支失败" }

Write-Host "`n开始推送 ...`n" -ForegroundColor Cyan
$ErrorActionPreference = "Continue"
& git push $pushUrl main
$code = $LASTEXITCODE
$ErrorActionPreference = "Stop"

# 无论成功失败，都把带 token 的地址从配置里去掉
& git remote set-url origin $remoteUrl 2>$null

if ($code -eq 0) {
    Write-Host "`n推送成功：$remoteUrl" -ForegroundColor Green
    Write-Host "现在去 https://github.com/settings/tokens 删掉这个 token（一次一用）。" -ForegroundColor Yellow
} else {
    Write-Host "`n推送失败（退出码 $code），常见原因：" -ForegroundColor Red
    Write-Host "  1. 仓库还没在 GitHub 上创建 —— 先去 https://github.com/new 建 LabFlow-Test-Records" -ForegroundColor Yellow
    Write-Host "  2. token 没有 repo 权限或已过期 —— 重新生成，勾选 repo" -ForegroundColor Yellow
    Write-Host "  3. 网络连不上 github.com —— 浏览器能打开 GitHub 再试" -ForegroundColor Yellow
}
Write-Host ""
Read-Host "按回车关闭"
