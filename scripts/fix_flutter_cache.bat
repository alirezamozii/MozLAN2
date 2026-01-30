@echo off
echo ╔══════════════════════════════════════════════════════════════╗
echo ║          🔧 Flutter Cache Fix for MozLAN                     ║
echo ╚══════════════════════════════════════════════════════════════╝
echo.

:: Set Google mirrors
set "PUB_HOSTED_URL=https://pub.dev"
set "FLUTTER_STORAGE_BASE_URL=https://storage.googleapis.com"

echo [1/3] Cleaning Flutter cache...
cd /d "%~dp0..\ui"
call flutter clean
call flutter pub cache clean -f

echo.
echo [2/3] Resetting Flutter storage URL to default...
call flutter config --clear-features
call flutter config --no-analytics

echo.
echo [3/3] Re-downloading Flutter artifacts...
call flutter precache --windows

echo.
echo ✅ Flutter cache fixed! Try building again.
echo.
pause
