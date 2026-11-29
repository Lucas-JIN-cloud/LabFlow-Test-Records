# 一键跑 LabFlow 界面自动化测试（Selenium + 无头 Edge）
# 用法：双击 run.bat，或
#   powershell -ExecutionPolicy Bypass -File .\run-selenium.ps1
# 参数：
#   -AppPath    LabFlow 仓库路径（默认 test-evidence\LabFlow-1.3）
#   -Base       服务地址（默认 http://127.0.0.1:3100，独立端口，不占 3000）
#   -SkipInstall 跳过依赖安装
#   -Check      只检查环境，不跑用例
#   -KillStale  端口上有残留进程时先结束它

param(
    [string]$AppPath = "..\test-evidence\LabFlow-1.4\LabFlow-1.4-Mobile-Dynamic-LAN",
    [string]$Base = "http://127.0.0.1:3100",
    [switch]$SkipInstall,
    [switch]$Check,
    [switch]$KillStale,
    [switch]$Headed
)

$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }
$OutputEncoding = [System.Text.Encoding]::UTF8
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $here
$libs = Join-Path $here "libs"

# TEMP 指到项目内：某些环境的 %TEMP% 不可写，会让 Edge 报 "cannot create temp dir"
$runTmp = Join-Path $here ".tmp"
New-Item -ItemType Directory -Force -Path $runTmp | Out-Null
$env:TEMP = $runTmp
$env:TMP = $runTmp
$env:SE_CACHE_PATH = Join-Path $here ".selenium-cache"
$port = ([uri]$Base).Port

# ---------- 1. 找 Python（跳过 Microsoft Store 的占位程序） ----------
function Resolve-Python {
    $candidates = @()
    if ($env:LABFLOW_PYTHON) { $candidates += $env:LABFLOW_PYTHON }

    $pyLauncher = Get-Command py -ErrorAction SilentlyContinue
    if ($pyLauncher) {
        try {
            $real = & $pyLauncher.Source -3 -c "import sys; print(sys.executable)" 2>$null
            if ($LASTEXITCODE -eq 0 -and $real) { $candidates += $real.Trim() }
        } catch { }
    }

    $cmd = Get-Command python -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source -notmatch '\\WindowsApps\\') { $candidates += $cmd.Source }

    $candidates += @(
        (Join-Path $env:LOCALAPPDATA "Programs\Python\Python313\python.exe"),
        (Join-Path $env:LOCALAPPDATA "Programs\Python\Python312\python.exe"),
        (Join-Path $env:LOCALAPPDATA "Programs\Python\Python311\python.exe"),
        (Join-Path $env:USERPROFILE ".dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe"),
        "C:\Python312\python.exe",
        "C:\Python311\python.exe"
    )

    foreach ($exe in $candidates) {
        if (-not $exe -or -not (Test-Path $exe)) { continue }
        try {
            $ver = & $exe -c "import sys; print(sys.version.split()[0])" 2>$null
            if ($LASTEXITCODE -eq 0 -and $ver) {
                return [pscustomobject]@{ Exe = $exe; Version = $ver.Trim() }
            }
        } catch { }
    }
    return $null
}

$pyInfo = Resolve-Python
if (-not $pyInfo) {
    throw "找不到可用的 Python。请安装 Python 3.10+，或设置环境变量 LABFLOW_PYTHON。Microsoft Store 的 python 占位程序不能用。"
}
$py = $pyInfo.Exe
Write-Host "Python: $py（$($pyInfo.Version)）" -ForegroundColor Cyan

# ---------- 2. 依赖 ----------
if (-not $SkipInstall -and -not (Test-Path (Join-Path $libs "selenium"))) {
    Write-Host "正在安装 selenium ..." -ForegroundColor Cyan
    & $py -m pip install -r (Join-Path $here "requirements.txt") --target $libs `
        -i https://mirrors.cloud.tencent.com/pypi/simple --timeout 30
    if ($LASTEXITCODE -ne 0) { throw "依赖安装失败，请检查网络，或手动 pip install selenium" }
}

$env:PYTHONPATH = $libs
$env:PYTHONIOENCODING = "utf-8"
& $py -c "import sys, selenium; print('Python', sys.version.split()[0], '| selenium', selenium.__version__)"
if ($LASTEXITCODE -ne 0) { throw "Python 导入 selenium 失败。删掉 $libs 后重跑本脚本会自动重装。" }

if ($Check) {
    Write-Host "环境检查通过（-Check 模式，不跑用例）。" -ForegroundColor Green
    exit 0
}

# ---------- 3. 找 node ----------
function Resolve-Node {
    if ($env:LABFLOW_NODE -and (Test-Path $env:LABFLOW_NODE)) { return $env:LABFLOW_NODE }
    $cmd = Get-Command node -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $candidate = Join-Path $env:USERPROFILE ".dsh\dsh-runtimes\dsh-primary-runtime\dependencies\node\bin\node.exe"
    if (Test-Path $candidate) { return $candidate }
    return $null
}

$node = Resolve-Node
if (-not $node) { throw "找不到 node，无法启动 LabFlow。" }
$appDir = (Resolve-Path $AppPath).Path

# ---------- 4. 端口占用检查 ----------
function Get-ListenerPid([int]$port) {
    $line = netstat -ano | Select-String -Pattern "LISTENING" | Select-String -Pattern ":$port\s" | Select-Object -First 1
    if ($line) {
        $parts = ($line.Line -split '\s+') | Where-Object { $_ }
        return [int]$parts[-1]
    }
    return $null
}

$stalePid = Get-ListenerPid $port
if ($stalePid) {
    if ($KillStale) {
        Write-Host "结束端口 $port 上的残留进程 PID=$stalePid ..." -ForegroundColor DarkYellow
        Stop-Process -Id $stalePid -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 800
    } else {
        throw "端口 $port 已被 PID=$stalePid 占用（可能是上一次运行留下的）。关掉它，或加 -KillStale 重跑。"
    }
}

# ---------- 5. 启动服务 ----------
$env:PORT = "$port"
$env:HOST = "127.0.0.1"
Write-Host "启动 LabFlow（$AppPath）于端口 $port ..." -ForegroundColor Cyan
$srv = Start-Process -FilePath $node -ArgumentList "src/server.js" `
    -WorkingDirectory $appDir -PassThru -WindowStyle Hidden `
    -RedirectStandardOutput (Join-Path $here "server.log") `
    -RedirectStandardError (Join-Path $here "server.err.log")

$healthy = $false
for ($i = 0; $i -lt 40; $i++) {
    Start-Sleep -Milliseconds 250
    try { Invoke-RestMethod "$Base/api/health" -TimeoutSec 2 | Out-Null; $healthy = $true; break } catch { }
}
if (-not $healthy) {
    Stop-Process -Id $srv.Id -Force -ErrorAction SilentlyContinue
    throw "服务启动失败：$Base/api/health 不可用，见 server.log / server.err.log"
}

$code = 1
try {
    # ---------- 6. 部署冒烟 ----------
    $env:LABFLOW_BASE = $Base
    Write-Host "`n部署冒烟（/api/health、/api/net）..." -ForegroundColor Cyan
    $smoke = & $py (Join-Path $here "check_net.py") 2>&1
    $smoke | Tee-Object -FilePath (Join-Path $here "smoke.log")
    if ($LASTEXITCODE -ne 0) {
        Write-Host "`n冒烟未通过，跳过 Selenium（先解决上面的 FAIL）" -ForegroundColor Red
        $code = 1
    } else {
        # ---------- 7. Selenium ----------
        $stdout = Join-Path $here "python-out.log"
        $stderr = Join-Path $here "python-err.log"
        if ($Headed) { $env:LABFLOW_HEADLESS = "0" } else { $env:LABFLOW_HEADLESS = "1" }
        Write-Host "`n开始执行 Selenium 用例（$(if($Headed){'有头模式'}else{'无头模式'}) ...`n" -ForegroundColor Cyan
        $proc = Start-Process -FilePath $py -ArgumentList @((Join-Path $here "test_labflow_ui.py")) `
            -NoNewWindow -Wait -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
        $code = $proc.ExitCode
        Get-Content $stdout -ErrorAction SilentlyContinue -Encoding UTF8
        if (Test-Path $stderr) {
            $errText = Get-Content $stderr -Raw -ErrorAction SilentlyContinue -Encoding UTF8
            if ($errText) { Write-Host "`n--- stderr ---`n$errText" -ForegroundColor DarkYellow }
        }
    }
}
finally {
    if ($srv) {
        Stop-Process -Id $srv.Id -Force -ErrorAction SilentlyContinue
        Write-Host "已停止本次启动的服务。" -ForegroundColor DarkGray
    }
}

Write-Host "`n截图目录：$here\shots" -ForegroundColor Cyan
Write-Host "结果文件：$here\report.json" -ForegroundColor Cyan
exit $code
