# HUSS HUSS HUSS Simulator - dev pipeline.
#   build  : rojo build the place file from source
#   backup : snapshot the current place file into backups\place (skipped when unchanged)
#   close  : gracefully close the Studio window that has the place open
#   open   : open the place file in Roblox Studio
#   cycle  : close -> build -> backup -> open
#   -Lab   : act on the animation lab (lab.project.json -> HussLab.rbxl) instead of the game
# Usage: powershell -ExecutionPolicy Bypass -File tools\dev.ps1 cycle [-Label some-note] [-Lab]
param(
    [Parameter(Position = 0)]
    [ValidateSet('build', 'backup', 'close', 'open', 'cycle')]
    [string]$Action = 'build',
    [string]$Label = '',
    [switch]$Lab
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$placeName = if ($Lab) { 'HussLab.rbxl' } else { 'HussHussHuss.rbxl' }
$project = if ($Lab) { 'lab.project.json' } else { 'dev.project.json' }
$place = Join-Path $root $placeName
$backupDir = Join-Path $root 'backups\place'
$keepBackups = 40

function Get-PlaceProcesses {
    @(Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like "*$placeName*" })
}

function Invoke-Close {
    # The place file is a build artifact (everything lives in source), so nothing is lost by
    # discarding Studio's copy. Studio marks the place dirty after a playtest and then shows a
    # "save changes?" prompt on close; when that happens the process is ended instead.
    $procs = Get-PlaceProcesses
    foreach ($p in $procs) {
        [void]$p.CloseMainWindow()
        if (-not $p.WaitForExit(4000)) {
            Stop-Process -Id $p.Id -Force -Confirm:$false
            [void]$p.WaitForExit(8000)
            Write-Host "close: Studio (PID $($p.Id)) had a save prompt; ended it without saving"
        }
    }
    Start-Sleep -Milliseconds 400
    $lock = "$place.lock"
    if (Test-Path $lock) { Remove-Item $lock -Force -Confirm:$false }
    $autoSaves = Join-Path $env:LOCALAPPDATA 'Roblox\RobloxStudio\AutoSaves'
    if (Test-Path $autoSaves) {
        Get-ChildItem $autoSaves -Filter (($placeName -replace '\.rbxl$', '') + '*') -ErrorAction SilentlyContinue | ForEach-Object { Remove-Item $_.FullName -Force -Confirm:$false }
    }
    Write-Host "close: closed $($procs.Count) Studio window(s)"
}

function Invoke-Build {
    Push-Location $root
    try {
        & rojo build $project -o $place
        if ($LASTEXITCODE -ne 0) { throw 'rojo build failed' }
    }
    finally { Pop-Location }
}

function Invoke-Backup {
    if (-not (Test-Path $place)) { Write-Host 'backup: no place file yet'; return }
    New-Item -ItemType Directory -Force $backupDir | Out-Null
    $hash = (Get-FileHash $place -Algorithm SHA256).Hash
    $latest = Get-ChildItem $backupDir -Filter '*.rbxl' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($latest -and ((Get-FileHash $latest.FullName -Algorithm SHA256).Hash -eq $hash)) {
        Write-Host "backup: unchanged since $($latest.Name)"
        return
    }
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $commit = ''
    try { $commit = (& git -C $root rev-parse --short HEAD 2>$null) } catch { $commit = '' }
    $name = "HussHussHuss_$stamp"
    if ($commit) { $name += "_$commit" }
    if ($Label) { $name += "_$($Label -replace '[^A-Za-z0-9_-]', '-')" }
    Copy-Item $place (Join-Path $backupDir "$name.rbxl")
    Write-Host "backup: wrote $name.rbxl"
    $old = Get-ChildItem $backupDir -Filter 'HussHussHuss_*.rbxl' | Sort-Object LastWriteTime -Descending | Select-Object -Skip $keepBackups
    foreach ($f in $old) { Remove-Item $f.FullName -Confirm:$false }
}

function Invoke-Open {
    Start-Process -FilePath $place
    Write-Host "open: launched $placeName"
}

switch ($Action) {
    'build' { Invoke-Build }
    'backup' { Invoke-Backup }
    'close' { Invoke-Close }
    'open' { Invoke-Open }
    'cycle' { Invoke-Close; Invoke-Build; if (-not $Lab) { Invoke-Backup }; Invoke-Open }
}
