@echo off
echo ========================================
echo   MozLAN Complete Rebuild Script
echo ========================================
echo.

REM Check if running from scripts directory
if not exist "..\main.go" (
    echo ERROR: Please run this script from the scripts directory
    pause
    exit /b 1
)

echo [Step 1/5] Checking wintun.dll...
if not exist "..\wintun.dll" (
    echo wintun.dll not found! Downloading...
    call download_wintun.bat
    if errorlevel 1 (
        echo ERROR: Failed to download wintun.dll
        pause
        exit /b 1
    )
) else (
    echo wintun.dll found!
)

echo.
echo [Step 2/5] Checking Go installation...
go version >nul 2>&1
if errorlevel 1 (
    echo ERROR: Go is not installed or not in PATH
    echo Please install Go from: https://go.dev/dl/
    pause
    exit /b 1
)
go version

echo.
echo [Step 3/5] Building Go DLL (mozlan_core.dll)...
cd ..
go build -buildmode=c-shared -o mozlan_core.dll .
if errorlevel 1 (
    echo ERROR: Failed to build Go DLL
    echo.
    echo Common issues:
    echo   - MinGW not installed: Run scripts\install_mingw.bat
    echo   - Missing dependencies: Run 'go mod tidy'
    echo.
    pause
    exit /b 1
)
echo Go DLL built successfully!

echo.
echo [Step 4/5] Copying DLL files to UI directory...
copy /Y mozlan_core.dll ui\mozlan_core.dll
copy /Y mozlan_core.h ui\mozlan_core.h
copy /Y wintun.dll ui\wintun.dll
echo Files copied!

echo.
echo [Step 5/5] Building Flutter app...
cd ui
call flutter clean
call flutter build windows --release
if errorlevel 1 (
    echo ERROR: Flutter build failed
    pause
    exit /b 1
)

echo.
echo [Step 6/6] Fixing Persian fonts...
cd ..
cd scripts
call fix_fonts.bat

echo.
echo ========================================
echo   BUILD SUCCESSFUL!
echo ========================================
echo.
echo Executable location:
echo   ui\build\windows\x64\runner\Release\mozlan_ui.exe
echo.
echo To run the app:
echo   cd ui\build\windows\x64\runner\Release
echo   mozlan_ui.exe
echo.
echo NOTE: Run as Administrator for TUN device creation!
echo.
pause
