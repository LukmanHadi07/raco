@echo off
setlocal
title Uninstaller Raco

echo.
echo  =============================================================
echo    Uninstaller Raco
echo  =============================================================
echo.

set "INSTALL_DIR=%LOCALAPPDATA%\Raco"

echo  [1/3] Menghapus dari User PATH...
powershell -NoProfile -Command ^
    "$dir = [Environment]::ExpandEnvironmentVariables('%%LOCALAPPDATA%%\Raco');" ^
    "$cur = [Environment]::GetEnvironmentVariable('Path', 'User');" ^
    "if ($cur) {" ^
    "    $parts = $cur -split ';' | Where-Object { $_ -ne '' -and $_.ToLower() -ne $dir.ToLower() };" ^
    "    [Environment]::SetEnvironmentVariable('Path', ($parts -join ';'), 'User');" ^
    "}"

echo  [2/3] Menghapus shortcut Desktop...
powershell -NoProfile -Command ^
    "$desktop = [Environment]::GetFolderPath('Desktop');" ^
    "$lnk = Join-Path $desktop 'Raco Cleaner.lnk';" ^
    "if (Test-Path $lnk) { Remove-Item $lnk -Force }"

echo  [3/3] Menghapus folder instalasi (%INSTALL_DIR%)...
echo.
echo  Raco berhasil dihapus dari sistem Anda.
echo  (Tidak ada file pribadi yang disentuh.)
echo.
pause

start /b "" cmd /c "timeout /t 1 /nobreak >nul & rmdir /s /q "%INSTALL_DIR%""
endlocal
