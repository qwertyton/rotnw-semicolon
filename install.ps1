param(
    [string]$GameRoot = ""
)

$ErrorActionPreference = "Stop"

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$metaPath = Join-Path $here "dist\patch.json"
$sourceBundle = Join-Path $here "dist\BRTNW_Main.bundle"

if (-not (Test-Path -LiteralPath $metaPath)) {
    throw "patch.json was not found: $metaPath"
}
if (-not (Test-Path -LiteralPath $sourceBundle)) {
    throw "patched bundle was not found: $sourceBundle"
}

$meta = Get-Content -LiteralPath $metaPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ([string]::IsNullOrWhiteSpace($GameRoot)) {
    $GameRoot = [string]$meta.targetGameRoot
}
$target = Join-Path $GameRoot ([string]$meta.targetRelativePath)

if (-not (Test-Path -LiteralPath $target)) {
    throw "The BetterRTNW loader bundle was not found: $target"
}

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToUpperInvariant()
}

$targetHash = Get-Sha256 $target
$patchedHash = ([string]$meta.patchedBundleSha256).ToUpperInvariant()
$baseHash = ([string]$meta.baseBundleSha256).ToUpperInvariant()
$sourceHash = Get-Sha256 $sourceBundle
$legacyHashes = @()
if ($meta.PSObject.Properties.Name -contains "legacyPatchedBundleSha256") {
    foreach ($value in $meta.legacyPatchedBundleSha256) {
        $legacyHashes += ([string]$value).ToUpperInvariant()
    }
}

if ($sourceHash -ne $patchedHash) {
    throw "dist\BRTNW_Main.bundle does not match patch.json. Rebuild it first."
}

if ($targetHash -eq $patchedHash) {
    Write-Host "Absorb after Boss Preset is already installed."
    Write-Host "Restart the game if the old build is still running."
    exit 0
}

$backupDir = Join-Path $env:LOCALAPPDATA "BetterRTNW\absorb-after-boss-preset"
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
$backup = Join-Path $backupDir "base-BRTNW_Main.bundle"
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$stampedBackup = Join-Path $backupDir ("base-BRTNW_Main-" + $stamp + ".bundle")

if ($targetHash -eq $baseHash) {
    Copy-Item -LiteralPath $target -Destination $backup -Force
    Copy-Item -LiteralPath $target -Destination $stampedBackup -Force
}
elseif ($legacyHashes -contains $targetHash) {
    if (-not (Test-Path -LiteralPath $backup) -or (Get-Sha256 $backup) -ne $baseHash) {
        throw @"
This loader is an older test build of this patch. The original BetterRTNW loader
backup was not found, so the patch cannot safely replace it.

Found SHA-256: $targetHash
Expected base SHA-256: $baseHash
"@
    }
    Copy-Item -LiteralPath $target -Destination ("legacy-BRTNW_Main-" + $stamp + ".bundle") -Force
}
else {
    throw @"
The installed BetterRTNW loader does not match the version this patch was built for.
Expected base SHA-256: $baseHash
Found SHA-256:          $targetHash

Update BetterRTNW first and rebuild this patch against the new loader.
No files were changed.
"@
}

$temp = Join-Path (Split-Path -Parent $target) (".BRTNW_Main.bundle.new-" + $PID)
$replaceBackup = Join-Path $backupDir ("replace-" + $stamp + ".bundle")
Copy-Item -LiteralPath $sourceBundle -Destination $temp -Force
try {
    [System.IO.File]::Replace($temp, $target, $replaceBackup)
}
finally {
    if (Test-Path -LiteralPath $temp) {
        Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
    }
}

$newHash = Get-Sha256 $target
if ($newHash -ne $patchedHash) {
    Copy-Item -LiteralPath $backup -Destination $target -Force
    throw "Verification failed. The original loader bundle was restored."
}

$state = [ordered]@{
    installedAt = (Get-Date).ToString("o")
    target = $target
    baseSha256 = $baseHash
    installedSha256 = $patchedHash
    backup = $backup
}
$state | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $backupDir "installed.json") -Encoding UTF8

$running = Get-Process -Name game -ErrorAction SilentlyContinue
Write-Host ""
Write-Host "Installed: Apocalypse Auto will now start after Boss Presets Apply."
Write-Host "Target:    $target"
Write-Host "Backup:    $backup"
if ($running) {
    Write-Host ""
    Write-Host "The game is still running. Fully close it and reopen it to load this change."
}
Write-Host ""
Write-Host "Open Boss Presets, choose a boss, and press Apply. The trait transfer runs in the background."
