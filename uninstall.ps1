param(
    [string]$GameRoot = ""
)

$ErrorActionPreference = "Stop"

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$metaPath = Join-Path $here "dist\patch.json"
if (-not (Test-Path -LiteralPath $metaPath)) {
    throw "patch.json was not found: $metaPath"
}
$meta = Get-Content -LiteralPath $metaPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ([string]::IsNullOrWhiteSpace($GameRoot)) {
    $GameRoot = [string]$meta.targetGameRoot
}
$target = Join-Path $GameRoot ([string]$meta.targetRelativePath)

$backupDir = Join-Path $env:LOCALAPPDATA "BetterRTNW\absorb-after-boss-preset"
$backup = Join-Path $backupDir "base-BRTNW_Main.bundle"
$patchedHash = ([string]$meta.patchedBundleSha256).ToUpperInvariant()
$baseHash = ([string]$meta.baseBundleSha256).ToUpperInvariant()
$allowedHashes = @($patchedHash)
if ($meta.PSObject.Properties.Name -contains "legacyPatchedBundleSha256") {
    foreach ($value in $meta.legacyPatchedBundleSha256) {
        $allowedHashes += ([string]$value).ToUpperInvariant()
    }
}

if (-not (Test-Path -LiteralPath $target)) {
    throw "The BetterRTNW loader bundle was not found: $target"
}
if (-not (Test-Path -LiteralPath $backup)) {
    throw "No backup was found at $backup"
}

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToUpperInvariant()
}

$targetHash = Get-Sha256 $target
$backupHash = Get-Sha256 $backup

if ($targetHash -eq $baseHash) {
    Write-Host "The original BetterRTNW loader is already restored."
    exit 0
}
if ($allowedHashes -notcontains $targetHash) {
    throw "The loader was changed by something else. Refusing to overwrite it. Target SHA-256: $targetHash"
}
if ($backupHash -ne $baseHash) {
    throw "The backup does not match the original loader. Refusing to restore it."
}

$temp = Join-Path (Split-Path -Parent $target) (".BRTNW_Main.bundle.restore-" + $PID)
$replaceBackup = Join-Path $backupDir ("restore-" + (Get-Date -Format "yyyyMMdd-HHmmss") + ".bundle")
Copy-Item -LiteralPath $backup -Destination $temp -Force
try {
    [System.IO.File]::Replace($temp, $target, $replaceBackup)
}
finally {
    if (Test-Path -LiteralPath $temp) {
        Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
    }
}

if ((Get-Sha256 $target) -ne $baseHash) {
    throw "Restore verification failed."
}

$statePath = Join-Path $backupDir "installed.json"
if (Test-Path -LiteralPath $statePath) {
    Remove-Item -LiteralPath $statePath -Force
}

Write-Host "Restored the original BetterRTNW loader. Restart the game to apply."
