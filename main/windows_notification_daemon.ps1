# ============================================================
#  Notiflyer: windows_notification_daemon.ps1
#  Author: Danilo Bussoni
#
#  This script was designed with a **zero-friction philosophy**.
#  All environment variables, functions, and runtime logic are 
#  intentionally kept in a single file rather than split into 
#  separate env, lib, or main scripts. 
#
#  The goal is to make it effortless for non-technical users:
#  just place this file (along with the .bat launcher) in the 
#  same folder as your Chromium-based browser’s downloads, run 
#  it once, in the target url run the applicable bookmarklet
#  and the notification daemon will start working 
#  immediately—no setup, no configuration, no dependencies.
#
#  Simplicity by design.
# ============================================================

# windows_notification_daemon.ps1
[void][System.Reflection.Assembly]::LoadWithPartialName("System.Windows.Forms")
[void][System.Reflection.Assembly]::LoadWithPartialName("System.Drawing")

# ENV
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$resultsPath = Join-Path $scriptDir "results.txt"
$logPath = Join-Path $scriptDir "NotifyIconContentsLog.txt"
$contentsPath = Join-Path $scriptDir "NotifyIconContents.txt"
$lockPath = Join-Path $scriptDir "windows_notification_daemon.lock"

# -----------------------------
# lockfile
# -----------------------------
if (Test-Path $lockPath) {
    $pidInLock = Get-Content $lockPath -ErrorAction SilentlyContinue
    if ([int]::TryParse($pidInLock, [ref]$null)) {
        if (Get-Process -Id $pidInLock -ErrorAction SilentlyContinue) {
            Write-Host "Another instance of the daemon is already running. Exiting..."
            exit
        } else {
            Set-Content -Path $lockPath -Value $PID
        }
    } else {
        Set-Content -Path $lockPath -Value $PID
    }
} else {
    Set-Content -Path $lockPath -Value $PID
}

Register-EngineEvent PowerShell.Exiting -Action { 
    if (Test-Path $lockPath) { Remove-Item $lockPath -ErrorAction SilentlyContinue }
}

# -----------------------------
# tray: Unique NotifyIcon
# -----------------------------
if (-not $global:NotifyIcon) {
    $global:NotifyIcon = New-Object System.Windows.Forms.NotifyIcon
    $global:NotifyIcon.Icon = [System.Drawing.SystemIcons]::Information
    $global:NotifyIcon.Visible = $true
}

function Show-Notification($text) {
    $timestamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    $entry = "$text [$timestamp]"

    # Get the last line of the log and remove the timestamp for comparison
    $lastLine = if (Test-Path $logPath) { (Get-Content -Path $logPath | Select-Object -Last 1) } else { "" }
    $lastText = if ($lastLine -match "^(.*)\s\[\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\]$") { $matches[1] } else { $lastLine }

    if ($lastText -ne $text) {
        Set-Content -Path $contentsPath -Value $text
        Add-Content -Path $logPath -Value $entry

        $global:NotifyIcon.BalloonTipTitle = $text
        $global:NotifyIcon.BalloonTipText  = "NOW PLAYING"
        $global:NotifyIcon.ShowBalloonTip(10000)
    }
}

# -----------------------------
# Init
# -----------------------------
if (-not (Test-Path $resultsPath)) {
    "" | Out-File -FilePath $resultsPath -Encoding UTF8
    Write-Host "Creating initial results.txt..."
}

$initialContent = Get-Content -Path $resultsPath -Raw
if ([string]::IsNullOrWhiteSpace($initialContent)) {
    $initialContent = "Starting Notification Pipeline"
}
Show-Notification $initialContent

Write-Host "Observing file: $resultsPath with FileSystemWatcher"

# -----------------------------
# FileSystemWatcher
# -----------------------------
$fsw = New-Object System.IO.FileSystemWatcher
$fsw.Path = Split-Path $resultsPath
$fsw.Filter = [System.IO.Path]::GetFileName($resultsPath)
$fsw.NotifyFilter = [System.IO.NotifyFilters]::LastWrite

Register-ObjectEvent $fsw Changed -Action {
    Start-Sleep -Milliseconds 100  # debounce
    try { $content = Get-Content -Path $resultsPath -Raw } catch { $content = "" }
    if (-not [string]::IsNullOrWhiteSpace($content)) {
        Show-Notification $content.Trim()
    }
}

$fsw.EnableRaisingEvents = $true

# Keep Alive
while ($true) { Start-Sleep -Seconds 5 }