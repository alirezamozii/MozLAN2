@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul 2>&1

echo ╔══════════════════════════════════════════════════════════════╗
echo ║         MozLAN Go Build Test                                 ║
echo ╚══════════════════════════════════════════════════════════════╝
echo.

set "SCRIPT_DIR=%~dp0"
set "SOURCE_DIR=%SCRIPT_DIR%..\"

cd /d "%SOURCE_DIR%"

:: Check Go
echo [1/3] Checking Go installation...
where go >nul 2>&1
if !errorlevel! neq 0 (
    echo ❌ Go not found!
    echo    Download from: https://go.dev/dl/
    pause
    exit /b 1
)
echo ✅ Go found
go version
echo.

:: Check GCC
echo [2/3] Checking GCC installation...
where gcc >nul 2>&1
if !errorlevel! neq 0 (
    echo ❌ GCC not found!
    echo    Run: scripts\install_mingw.bat
    pause
    exit /b 1
)
echo ✅ GCC found
gcc --version | findstr "gcc"
echo.

:: Test Go build
echo [3/3] Testing Go build...
echo.
set CGO_ENABLED=1
set GOOS=windows
set GOARCH=amd64

echo Building mozlan_core.dll...
go build -buildmode=c-shared -ldflags="-s -w" -o mozlan_core.dll main.go

if !errorlevel! equ 0 (
    echo.
    echo ═══════════════════════════════════════════════════════════════
    echo ✅ Go build successful!
    echo ═══════════════════════════════════════════════════════════════
    echo.
    echo Generated files:
    if exist "mozlan_core.dll" (
        echo   ✅ mozlan_core.dll
        dir mozlan_core.dll | findstr "mozlan_core.dll"
    )
    if exist "mozlan_core.h" (
        echo   ✅ mozlan_core.h
    )
    echo.
) else (
    echo.
    echo ═══════════════════════════════════════════════════════════════
    echo ❌ Go build failed!
    echo ═══════════════════════════════════════════════════════════════
    echo.
    echo Please check the error messages above.
    echo.
)

pause
