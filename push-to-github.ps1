# 一键把测试记录推到 GitHub
# 前提：已在 GitHub 网页上创建空仓库 LabFlow-Test-Records（不要勾 README）
# 用法：右键“使用 PowerShell 运行”，或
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
if ([string]::IsNullOrWhiteSpace($plain)) { throw "没有输入 token" }

# 用带 token 的地址推送，推完立刻把 remote 改回干净地址，避免 token 留在配置里
$pushUrl = "https://$($User):$($plain)@github.com/$User/$Repo.git"

& git remote remove origin 2>$null
& git remote add origin $remoteUrl
& git branch -M main

Write-Host "`n开始推送 ...`n" -ForegroundColor Cyan
& git push $pushUrl main
$code = $LASTEXITCODE

& git remote set-url origin $remoteUrl

if ($code -eq 0) {
    Write-Host "`n推送成功：$remoteUrl" -ForegroundColor Green
    Write-Host "博客里的链接可以直接用了。" -ForegroundColor Green
} else {
    Write-Host "`n推送失败（退出码 $code）。常见原因：" -ForegroundColor Red
    Write-Host "  1. 仓库还没在 GitHub 上创建" -ForegroundColor Yellow
    Write-Host "  2. token 没有 repo 权限或已过期" -ForegroundColor Yellow
    Write-Host "  3. 网络连不上 github.com（需要代理/VPN）" -ForegroundColor Yellow
}
