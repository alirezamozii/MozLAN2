@echo off
echo ========================================
echo   Quick Test - Rebuild DLL Only
echo ========================================
echo.

if not exist "..\main.go" (
    echo ERROR: Please run from scripts directory
    pause
    exit /b 1
)

echo [1/3] Building Go DLL...
cd ..
go build -buildmode=c-shared -o mozlan_core.dll .
if errorlevel 1 (
    echo ERROR: Build failed
    pause
    exit /b 1
)

echo [2/3] Copying to UI...
copy /Y mozlan_core.dll ui\mozlan_core.dll
copy /Y mozlan_core.h ui\mozlan_core.h

echo [3/3] Copying to Release build (if exists)...
if exist "ui\build\windows\x64\runner\Release\" (
    copy /Y mozlan_core.dll ui\build\windows\x64\runner\Release\mozlan_core.dll
    echo Copied to Release directory
)

echo.
echo ========================================
echo   DLL Updated Successfully!
echo ========================================
echo.
echo You can now test the app without rebuilding Flutter
echo Just run: ui\build\windows\x64\runner\Release\mozlan_ui.exe
echo.
pause
