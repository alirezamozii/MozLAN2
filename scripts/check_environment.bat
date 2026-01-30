@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul 2>&1

echo ╔══════════════════════════════════════════════════════════════╗
echo ║         MozLAN Build Environment Checker                     ║
echo ╚══════════════════════════════════════════════════════════════╝
echo.

set "ALL_OK=1"

:: Check Go
echo [1/5] Checking Go...
where go >nul 2>&1
if !errorlevel! equ 0 (
    echo ✅ Go is installed
    go version
) else (
    echo ❌ Go is NOT installed
    echo    Download from: https://go.dev/dl/
    set "ALL_OK=0"
)
echo.

:: Check GCC
echo [2/5] Checking GCC (MinGW)...
where gcc >nul 2>&1
if !errorlevel! equ 0 (
    echo ✅ GCC is installed
    gcc --version | findstr "gcc"
) else (
    echo ❌ GCC is NOT installed
    echo    Run: scripts\install_mingw.bat
    set "ALL_OK=0"
)
echo.

:: Check Flutter
echo [3/5] Checking Flutter...
where flutter >nul 2>&1
if !errorlevel! equ 0 (
    echo ✅ Flutter is installed
    flutter --version | findstr "Flutter"
) else (
    echo ❌ Flutter is NOT installed
    echo    Download from: https://flutter.dev/docs/get-started/install/windows
    set "ALL_OK=0"
)
echo.

:: Check Git
echo [4/5] Checking Git...
where git >nul 2>&1
if !errorlevel! equ 0 (
    echo ✅ Git is installed
    git --version
) else (
    echo ⚠️  Git is NOT installed (optional but recommended)
    echo    Download from: https://git-scm.com/download/win
)
echo.

:: Check Android SDK (optional)
echo [5/5] Checking Android SDK (optional)...
if exist "%LOCALAPPDATA%\Android\Sdk" (
    echo ✅ Android SDK found at: %LOCALAPPDATA%\Android\Sdk
) else if exist "C:\Users\%USERNAME%\AppData\Local\Android\Sdk" (
    echo ✅ Android SDK found at: C:\Users\%USERNAME%\AppData\Local\Android\Sdk
) else (
    echo ⚠️  Android SDK not found (only needed for Android builds)
    echo    Install Android Studio from: https://developer.android.com/studio
)
echo.

:: Summary
echo ═══════════════════════════════════════════════════════════════
if !ALL_OK! equ 1 (
    echo ✅ All required tools are installed!
    echo    You can now run: scripts\full_build.bat
) else (
    echo ❌ Some required tools are missing!
    echo    Please install the missing tools and try again.
)
echo ═══════════════════════════════════════════════════════════════
echo.
pause
