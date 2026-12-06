@echo off
setlocal EnableDelayedExpansion

:: ============================================================================
:: raco.cmd - Perintah CLI cepat untuk Raco (Si Rakun Pembersih Windows 11)
:: Bisa dipanggil dari folder mana saja setelah install.bat dijalankan.
:: ============================================================================

set "NEED_ELEVATE=0"
set "ARGS="
for %%A in (%*) do (
    if /I "%%~A"=="--admin" (
        set "NEED_ELEVATE=1"
    ) else if /I "%%~A"=="--elevate" (
        set "NEED_ELEVATE=1"
    ) else (
        set "ARGS=!ARGS! %%A"
    )
)

if "%NEED_ELEVATE%"=="1" (
    net session >nul 2>&1
    if !errorlevel! neq 0 (
        powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -ArgumentList '!ARGS!' -Verb RunAs"
        exit /b
    )
)

:: Cari bash.exe (Git Bash / MSYS2 / WSL)
set "BASH_EXE="
if exist "%ProgramFiles%\Git\bin\bash.exe" (
    set "BASH_EXE=%ProgramFiles%\Git\bin\bash.exe"
) else if exist "%ProgramFiles(x86)%\Git\bin\bash.exe" (
    set "BASH_EXE=%ProgramFiles(x86)%\Git\bin\bash.exe"
) else if exist "%LocalAppData%\Programs\Git\bin\bash.exe" (
    set "BASH_EXE=%LocalAppData%\Programs\Git\bin\bash.exe"
) else if exist "C:\msys64\usr\bin\bash.exe" (
    set "BASH_EXE=C:\msys64\usr\bin\bash.exe"
) else (
    for /f "delims=" %%i in ('where bash.exe 2^>nul') do (
        if not defined BASH_EXE set "BASH_EXE=%%i"
    )
)

if not defined BASH_EXE (
    echo [Raco] bash.exe tidak ditemukan di Windows Anda.
    echo Install Git for Windows (https://git-scm.com/download/win) atau aktifkan WSL.
    exit /b 1
)

:: Pindah sementara ke folder Raco agar kompatibel penuh dengan WSL & Git Bash
pushd "%~dp0"
"%BASH_EXE%" ./raco.sh %ARGS%
set "EXIT_CODE=%errorlevel%"
popd

exit /b %EXIT_CODE%
