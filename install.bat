@echo off
setlocal EnableDelayedExpansion
title Installer Raco - Pembersih Storage Windows 7 / 10 / 11

echo.
echo  =============================================================
echo    Raco Installer - Si Rakun Pembersih Windows 7 / 10 / 11
echo  =============================================================
echo.

set "SRC_DIR=%~dp0"
set "INSTALL_DIR=%LOCALAPPDATA%\Raco"

echo  [1/4] Menyiapkan folder instalasi...
echo        Lokasi: %INSTALL_DIR%
if not exist "%INSTALL_DIR%" mkdir "%INSTALL_DIR%"

echo  [2/4] Menyalin file Raco...
copy /Y "%SRC_DIR%raco.sh" "%INSTALL_DIR%\raco.sh" >nul
copy /Y "%SRC_DIR%raco.cmd" "%INSTALL_DIR%\raco.cmd" >nul
copy /Y "%SRC_DIR%uninstall.bat" "%INSTALL_DIR%\uninstall.bat" >nul
if not exist "%INSTALL_DIR%\whitelist.conf" (
    copy /Y "%SRC_DIR%whitelist.conf" "%INSTALL_DIR%\whitelist.conf" >nul
)

echo  [3/4] Mendaftarkan perintah 'raco' ke PATH Windows...
powershell -NoProfile -Command ^
    "$dir = [Environment]::ExpandEnvironmentVariables('%%LOCALAPPDATA%%\Raco');" ^
    "$cur = [Environment]::GetEnvironmentVariable('Path', 'User');" ^
    "if (-not $cur) { $cur = '' }" ^
    "$parts = $cur -split ';' | Where-Object { $_ -ne '' };" ^
    "if ($parts -notcontains $dir) {" ^
    "    $newPath = ($parts + $dir) -join ';';" ^
    "    [Environment]::SetEnvironmentVariable('Path', $newPath, 'User');" ^
    "    Write-Host '        Berhasil ditambahkan ke User PATH.';" ^
    "} else {" ^
    "    Write-Host '        Sudah terdaftar di User PATH.';" ^
    "}"

echo  [4/4] Membuat shortcut 'Raco Cleaner' di Desktop...
powershell -NoProfile -Command ^
    "$WshShell = New-Object -ComObject WScript.Shell;" ^
    "$desktop = [Environment]::GetFolderPath('Desktop');" ^
    "$lnk = $WshShell.CreateShortcut((Join-Path $desktop 'Raco Cleaner.lnk'));" ^
    "$lnk.TargetPath = [Environment]::ExpandEnvironmentVariables('%%LOCALAPPDATA%%\Raco\raco.cmd');" ^
    "$lnk.Arguments = '--admin';" ^
    "$lnk.WorkingDirectory = [Environment]::ExpandEnvironmentVariables('%%LOCALAPPDATA%%\Raco');" ^
    "$lnk.Description = 'Raco - Safe Deep Cleaner untuk Windows 7, 10 & 11';" ^
    "$lnk.IconLocation = 'cleanmgr.exe,0';" ^
    "$lnk.Save();"

echo.
echo  =============================================================
echo    INSTALASI RACO SELESAI!
echo  =============================================================
echo.
echo  Cara pakai paling mudah:
echo   1) Klik 2x ikon "Raco Cleaner" di Desktop Anda.
echo.
echo   2) Atau buka CMD BARU dari folder mana saja, lalu ketik:
echo        raco              -^> Buka menu interaktif
echo        raco scan         -^> Scan sampah saja (aman, tanpa hapus)
echo        raco clean        -^> Scan lalu bersihkan sampah
echo        raco status       -^> Cek kapasitas storage Windows
echo        raco --admin      -^> Jalankan langsung sebagai Administrator
echo.
echo  Catatan: Tutup CMD lama dan buka CMD baru agar perintah 'raco' aktif.
echo.
pause
endlocal
