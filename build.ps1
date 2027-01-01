param(
    [string]$OutputDir = "",
    [switch]$SkipTests,
    [switch]$BootstrapOnly
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

$pyDir = Join-Path $root ".build-python"
$py = Join-Path $pyDir "python.exe"
$pythonVersion = "3.12.10"
$pythonZip = "python-$pythonVersion-embed-amd64.zip"
$pythonUrl = "https://www.python.org/ftp/python/$pythonVersion/$pythonZip"

function Invoke-Download([string]$Url, [string]$OutFile) {
    $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
    if ($curl) {
        & curl.exe -sSL --fail --max-time 300 -o $OutFile $Url
        if ($LASTEXITCODE -ne 0) { throw "download failed: $Url" }
    } else {
        Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $OutFile
    }
}

if (-not (Test-Path $py)) {
    Write-Host "Bootstrapping portable Python $pythonVersion into .build-python ..."
    New-Item -ItemType Directory -Force -Path $pyDir | Out-Null
    $zipPath = Join-Path $env:TEMP $pythonZip
    Invoke-Download $pythonUrl $zipPath
    Expand-Archive -Path $zipPath -DestinationPath $pyDir -Force
    Remove-Item $zipPath -Force -ErrorAction SilentlyContinue
    $pth = Join-Path $pyDir "python312._pth"
    if (Test-Path $pth) {
        $lines = Get-Content $pth
        $lines = $lines | ForEach-Object { if ($_ -eq "#import site") { "import site" } else { $_ } }
        Set-Content -Path $pth -Value $lines -Encoding ASCII
    }
    $getPip = Join-Path $pyDir "get-pip.py"
    Invoke-Download "https://bootstrap.pypa.io/get-pip.py" $getPip
    & $py $getPip --no-warn-script-location
    if ($LASTEXITCODE -ne 0) { throw "get-pip failed" }
    Remove-Item $getPip -Force -ErrorAction SilentlyContinue
}

$reqStamp = Join-Path $pyDir ".requirements-installed"
$reqFile = Join-Path $root "requirements-build.txt"
$needInstall = -not (Test-Path $reqStamp)
if (-not $needInstall) {
    $needInstall = (Get-Item $reqFile).LastWriteTimeUtc -gt (Get-Item $reqStamp).LastWriteTimeUtc
}
if ($needInstall) {
    Write-Host "Installing build dependencies ..."
    & $py -m pip install --disable-pip-version-check --no-warn-script-location -r $reqFile
    if ($LASTEXITCODE -ne 0) { throw "pip install failed" }
    Set-Content -Path $reqStamp -Value (Get-Date).ToString("o") -Encoding ASCII
}
if ($BootstrapOnly) { exit 0 }

function Run-Py([string]$Script, [string[]]$ScriptArgs = @()) {
    Write-Host "`n>>> python $Script $($ScriptArgs -join ' ')"
    & $py (Join-Path $root $Script) @ScriptArgs
    if ($LASTEXITCODE -ne 0) { throw "failed: $Script (exit $LASTEXITCODE)" }
}

if (-not $SkipTests) {
    Run-Py "tools\test_loader_framework.py"
    Run-Py "tools\test_bridge.py"
    Run-Py "tools\test_target_auto.py"
    Run-Py "tools\test_boss_presets.py"
    Run-Py "tools\test_boss_target_auto.py"
    Run-Py "tools\test_boss_presets_stunts.py"
    Run-Py "tools\test_apocalypse_auto.py"
    Run-Py "tools\test_pet_auto_switch.py"
    Run-Py "standalone\test_stock_flow.py"
    Run-Py "standalone\test_menu.py"
    Run-Py "standalone\test_updater.py"
}

Run-Py "tools\build_loader.py"
Run-Py "tools\verify_bundle.py"
if (-not $SkipTests) {
    Run-Py "tools\test_runtime_wrapper.py"
    Run-Py "tools\test_loader_runtime.py"
}

if (-not $OutputDir) {
    $OutputDir = if ($env:ROTNW_OUTPUT_DIR) { $env:ROTNW_OUTPUT_DIR } else { "D:\rotnw-semicolon" }
}
$env:ROTNW_OUTPUT_DIR = $OutputDir
Run-Py "standalone\build.py"
if (-not $SkipTests) {
    Run-Py "standalone\test_installer.py" @((Join-Path $OutputDir "rotnw-semicolon.exe"))
}

Write-Host "`nBuild complete: $OutputDir"
