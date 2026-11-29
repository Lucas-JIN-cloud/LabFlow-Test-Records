# 手动下载与本机 Edge 匹配的 msedgedriver（仅当 driver\msedgedriver.exe 缺失或版本不匹配时用）
# 用法：powershell -ExecutionPolicy Bypass -File .\download-driver.ps1
#       powershell -ExecutionPolicy Bypass -File .\download-driver.ps1 -Version 158.0.4370.45

param(
    [string]$Version = ""
)

$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$outDir = Join-Path $here "driver"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

# 1. 取本机 Edge 版本
$edgePaths = @(
    "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    "C:\Program Files\Microsoft\Edge\Application\msedge.exe"
)
if (-not $Version) {
    $edge = $edgePaths | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $edge) { throw "找不到 Edge，请确认已安装 Microsoft Edge" }
    $Version = (Get-Item $edge).VersionInfo.ProductVersion
    Write-Host "本机 Edge 版本：$Version" -ForegroundColor Cyan
}

# 2. 下载（微软官方地址，失败再试旧 CDN）
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$urls = @(
    "https://msedgedriver.microsoft.com/$Version/edgedriver_win64.zip",
    "https://msedgedriver.azureedge.net/$Version/edgedriver_win64.zip"
)
$zip = Join-Path $env:TEMP "edgedriver_$Version.zip"
$ok = $false
foreach ($u in $urls) {
    try {
        Write-Host "尝试下载：$u" -ForegroundColor DarkGray
        Invoke-WebRequest -Uri $u -OutFile $zip -TimeoutSec 120 -UseBasicParsing
        $ok = $true
        break
    } catch {
        Write-Host "  失败：$($_.Exception.Message)" -ForegroundColor DarkYellow
    }
}
if (-not $ok) {
    throw "下载失败。请用浏览器手动打开 https://msedgedriver.microsoft.com/$Version/edgedriver_win64.zip ，解压后把 msedgedriver.exe 放到 $outDir"
}

# 3. 解压并放到 driver 目录
$tmp = Join-Path $env:TEMP "edgedriver_$Version"
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
Expand-Archive -Path $zip -DestinationPath $tmp -Force
Copy-Item (Join-Path $tmp "msedgedriver.exe") (Join-Path $outDir "msedgedriver.exe") -Force
Remove-Item $zip -Force -ErrorAction SilentlyContinue

$exe = Join-Path $outDir "msedgedriver.exe"
$ver = & $exe --version 2>&1 | Select-Object -First 1
Write-Host "已就绪：$ver" -ForegroundColor Green
Write-Host "位置：$exe" -ForegroundColor Green
