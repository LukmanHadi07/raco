# ==============================================================================
# Raco One-Line Installer for Windows 7 / 10 / 11 (PowerShell)
# Usage:
#   irm https://raw.githubusercontent.com/LukmanHadi07/raco/master/install.ps1 | iex
# ==============================================================================

param(
    [string]$Repo = "LukmanHadi07/raco",
    [string]$Branch = "master"
)

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "  =============================================================" -ForegroundColor Cyan
Write-Host "    Raco Installer - Si Rakun Pembersih Windows 7 / 10 / 11" -ForegroundColor Cyan
Write-Host "  =============================================================" -ForegroundColor Cyan
Write-Host ""

$InstallDir = Join-Path $env:LOCALAPPDATA "Raco"
$BaseUrl = "https://raw.githubusercontent.com/$Repo/$Branch"

Write-Host "  [1/4] Menyiapkan folder instalasi: $InstallDir"
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null

Write-Host "  [2/4] Mengunduh file Raco dari GitHub ($Repo@$Branch)..."
$Files = @("raco.sh", "raco.cmd", "uninstall.bat")
foreach ($f in $Files) {
    $dest = Join-Path $InstallDir $f
    Invoke-WebRequest -Uri "$BaseUrl/$f" -OutFile $dest -UseBasicParsing
}

# Normalize raco.sh line endings to LF for Bash/WSL compatibility
$shPath = Join-Path $InstallDir "raco.sh"
$shContent = [System.IO.File]::ReadAllText($shPath).Replace("`r`n", "`n")
[System.IO.File]::WriteAllText($shPath, $shContent, (New-Object System.Text.UTF8Encoding($false)))

$wlPath = Join-Path $InstallDir "whitelist.conf"
if (-not (Test-Path $wlPath)) {
    Invoke-WebRequest -Uri "$BaseUrl/whitelist.conf" -OutFile $wlPath -UseBasicParsing
}

Write-Host "  [3/4] Mendaftarkan perintah 'raco' ke User PATH..."
$curPath = [Environment]::GetEnvironmentVariable("Path", "User")
if (-not $curPath) { $curPath = "" }
$parts = $curPath -split ";" | Where-Object { $_ -ne "" }
if ($parts -notcontains $InstallDir) {
    $newPath = ($parts + $InstallDir) -join ";"
    [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
    Write-Host "        Berhasil ditambahkan ke User PATH." -ForegroundColor Green
} else {
    Write-Host "        Sudah terdaftar di User PATH." -ForegroundColor DarkGray
}

Write-Host "  [4/4] Membuat shortcut 'Raco Cleaner' di Desktop..."
$WshShell = New-Object -ComObject WScript.Shell
$Desktop = [Environment]::GetFolderPath("Desktop")
$Shortcut = $WshShell.CreateShortcut((Join-Path $Desktop "Raco Cleaner.lnk"))
$Shortcut.TargetPath = Join-Path $InstallDir "raco.cmd"
$Shortcut.Arguments = "--admin"
$Shortcut.WorkingDirectory = $InstallDir
$Shortcut.Description = "Raco - Safe Deep Cleaner untuk Windows 7, 10 & 11"
$Shortcut.IconLocation = "cleanmgr.exe,0"
$Shortcut.Save()

Write-Host ""
Write-Host "  =============================================================" -ForegroundColor Green
Write-Host "    INSTALASI RACO SELESAI!" -ForegroundColor Green
Write-Host "  =============================================================" -ForegroundColor Green
Write-Host ""
Write-Host "  Cara pakai:"
Write-Host "    1) Klik 2x ikon 'Raco Cleaner' di Desktop Anda."
Write-Host "    2) Atau buka CMD baru dan ketik: raco, raco scan, raco clean, raco status"
Write-Host ""
