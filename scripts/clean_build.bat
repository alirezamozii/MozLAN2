@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul 2>&1

echo ╔══════════════════════════════════════════════════════════════╗
echo ║         MozLAN Clean Build Script                            ║
echo ╚══════════════════════════════════════════════════════════════╝
echo.

set "SCRIPT_DIR=%~dp0"
set "SOURCE_DIR=%SCRIPT_DIR%..\"
set "UI_DIR=%SOURCE_DIR%ui"

echo 🧹 Cleaning build artifacts...
echo.

:: Clean Go build
echo [1/4] Cleaning Go build...
cd /d "%SOURCE_DIR%"
if exist "mozlan_core.dll" del /F /Q "mozlan_core.dll"
if exist "mozlan_core.h" del /F /Q "mozlan_core.h"
echo ✅ Go artifacts cleaned

:: Clean Flutter build
echo [2/4] Cleaning Flutter build...
cd /d "%UI_DIR%"
if exist "build" (
    call flutter clean >nul 2>&1
    echo ✅ Flutter build cleaned
) else (
    echo ⚠️  No Flutter build found
)

:: Clean release folder
echo [3/4] Cleaning release folder...
cd /d "%SOURCE_DIR%"
if exist "MozLAN_Final_Release" (
    rmdir /S /Q "MozLAN_Final_Release"
    echo ✅ Release folder cleaned
) else (
    echo ⚠️  No release folder found
)

:: Clean logs
echo [4/4] Cleaning logs...
if exist "%SOURCE_DIR%build_log.txt" del /F /Q "%SOURCE_DIR%build_log.txt"
if exist "%SCRIPT_DIR%build_log.txt" del /F /Q "%SCRIPT_DIR%build_log.txt"
echo ✅ Logs cleaned

echo.
echo ═══════════════════════════════════════════════════════════════
echo ✅ Clean complete! You can now run a fresh build.
echo ═══════════════════════════════════════════════════════════════
echo.
pause
