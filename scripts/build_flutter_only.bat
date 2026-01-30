@echo off
echo ========================================
echo   Build Flutter App Only
echo ========================================
echo.

if not exist "..\ui\pubspec.yaml" (
    echo ERROR: Please run from scripts directory
    pause
    exit /b 1
)

echo [1/3] Cleaning previous build...
cd ..\ui
call flutter clean

echo.
echo [2/3] Building Flutter app...
call flutter build windows --release
if errorlevel 1 (
    echo ERROR: Flutter build failed
    pause
    exit /b 1
)

echo.
echo [3/3] Fixing Persian fonts...
cd ..\scripts
call fix_fonts.bat

echo.
echo ========================================
echo   BUILD SUCCESSFUL!
echo ========================================
echo.
echo Run: ui\build\windows\x64\runner\Release\mozlan_ui.exe
echo.
pause
