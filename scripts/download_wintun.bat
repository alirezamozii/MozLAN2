@echo off
echo ========================================
echo   Downloading wintun.dll
echo ========================================
echo.

set WINTUN_VERSION=0.14.1
set WINTUN_URL=https://www.wintun.net/builds/wintun-%WINTUN_VERSION%.zip
set TEMP_DIR=%TEMP%\wintun_download

echo [1/5] Creating temp directory...
if exist "%TEMP_DIR%" rmdir /s /q "%TEMP_DIR%"
mkdir "%TEMP_DIR%"

echo [2/5] Downloading wintun-%WINTUN_VERSION%.zip...
powershell -Command "Invoke-WebRequest -Uri '%WINTUN_URL%' -OutFile '%TEMP_DIR%\wintun.zip'"
if errorlevel 1 (
    echo ERROR: Failed to download wintun.dll
    echo Please download manually from: https://www.wintun.net/
    pause
    exit /b 1
)

echo [3/5] Extracting archive...
powershell -Command "Expand-Archive -Path '%TEMP_DIR%\wintun.zip' -DestinationPath '%TEMP_DIR%' -Force"
if errorlevel 1 (
    echo ERROR: Failed to extract archive
    pause
    exit /b 1
)

echo [4/5] Copying wintun.dll to project directories...

REM Copy to main directory
copy /Y "%TEMP_DIR%\wintun\bin\amd64\wintun.dll" "..\wintun.dll"
if errorlevel 1 (
    echo WARNING: Failed to copy to main directory
)

REM Copy to UI directory
copy /Y "%TEMP_DIR%\wintun\bin\amd64\wintun.dll" "..\ui\wintun.dll"
if errorlevel 1 (
    echo WARNING: Failed to copy to UI directory
)

REM Copy to UI build directory (if exists)
if exist "..\ui\build\windows\x64\runner\Release\" (
    copy /Y "%TEMP_DIR%\wintun\bin\amd64\wintun.dll" "..\ui\build\windows\x64\runner\Release\wintun.dll"
    echo Copied to Release build directory
)

echo [5/5] Cleaning up...
rmdir /s /q "%TEMP_DIR%"

echo.
echo ========================================
echo   SUCCESS! wintun.dll installed
echo ========================================
echo.
echo Files copied to:
echo   - MozLAN\wintun.dll
echo   - MozLAN\ui\wintun.dll
echo.
pause
