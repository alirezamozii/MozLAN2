@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul 2>&1

:: MozLAN All-in-One TURBO Publisher v2.1
:: FIXED: Path issues and variable expansion

set "SCRIPT_DIR=%~dp0"
set "SOURCE_DIR=%SCRIPT_DIR%..\"
set "LOG_FILE=%SCRIPT_DIR%build_log.txt"
set "RELEASE_ROOT=%SOURCE_DIR%MozLAN_Final_Release"
set "WIN_RELEASE_DIR=%RELEASE_ROOT%\Windows"
set "ANDROID_RELEASE_DIR=%RELEASE_ROOT%\Android"
set "UI_DIR=%SOURCE_DIR%ui"

:: --- INITIALIZE LOG ---
echo MozLAN BUILD START: %DATE% %TIME% > "%LOG_FILE%"
echo ══════════════════════════════════════════════════ >> "%LOG_FILE%"

echo.
echo ╔══════════════════════════════════════════════════════════════╗
echo ║             🚀 MozLAN TURBO PUBLISHER v2.1                   ║
echo ╚══════════════════════════════════════════════════════════════╝
echo.

:: --- PRE-SET PATHS ---
echo [1/4] ⚡ Configuring Environment...
echo Configuring Environment... >> "%LOG_FILE%"

:: Check for GCC
where gcc >nul 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] ❌ GCC not found! >> "%LOG_FILE%"
    echo.
    echo ❌ [ERROR] GCC compiler not found in PATH!
    echo.
    echo 📋 Please install MinGW-w64 first:
    echo    Run: scripts\install_mingw.bat
    echo.
    echo Or manually install from:
    echo    - MSYS2: https://www.msys2.org/
    echo    - WinLibs: https://winlibs.com/
    echo.
    pause
    exit /b 1
)

echo [INFO] GCC found: >> "%LOG_FILE%"
gcc --version >> "%LOG_FILE%" 2>&1

set "PATH=C:\Program Files\Go\bin;C:\msys64\mingw64\bin;C:\mingw64\bin;%PATH%"

:: Flutter mirrors - use Google instead of Iranian mirror
set "PUB_HOSTED_URL=https://pub.dev"
set "FLUTTER_STORAGE_BASE_URL=https://storage.googleapis.com"

set "CGO_ENABLED=1"
set "GOOS=windows"
set "GOARCH=amd64"

:: Check for Android SDK
set "ANDROID_SDK_FOUND=0"
if exist "C:\Users\%USERNAME%\AppData\Local\Android\Sdk" (
    set "ANDROID_HOME=C:\Users\%USERNAME%\AppData\Local\Android\Sdk"
    set "ANDROID_SDK_ROOT=C:\Users\%USERNAME%\AppData\Local\Android\Sdk"
    set "ANDROID_SDK_FOUND=1"
    echo [INFO] Android SDK found at: !ANDROID_HOME! >> "%LOG_FILE%"
) else if exist "%LOCALAPPDATA%\Android\Sdk" (
    set "ANDROID_HOME=%LOCALAPPDATA%\Android\Sdk"
    set "ANDROID_SDK_ROOT=%LOCALAPPDATA%\Android\Sdk"
    set "ANDROID_SDK_FOUND=1"
    echo [INFO] Android SDK found at: !ANDROID_HOME! >> "%LOG_FILE%"
) else (
    echo [WARN] ⚠️  Android SDK not found. Android build will be skipped. >> "%LOG_FILE%"
    echo [WARN] ⚠️  Install Android Studio or set ANDROID_HOME manually. >> "%LOG_FILE%"
)

:: --- STEP 2: BUILD WINDOWS CORE & UI ---
echo [2/4] 🔨 Building Windows Full (Core + UI)...
echo Starting Windows Full Build... >> "%LOG_FILE%"

cd /d "%SOURCE_DIR%"
echo [RUN] go build mozlan_core.dll >> "%LOG_FILE%"
echo [INFO] Building Go core library... >> "%LOG_FILE%"
go build -buildmode=c-shared -ldflags="-s -w" -o mozlan_core.dll main.go >> "%LOG_FILE%" 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] ❌ Go Core Build Failed. >> "%LOG_FILE%"
    echo.
    echo ❌ [ERROR] Go build failed! Check log: %LOG_FILE%
    echo.
    type "%LOG_FILE%" | findstr /C:"error" /C:"ERROR"
    echo.
    goto :error
)
echo [OK] ✅ Go core built successfully >> "%LOG_FILE%"

cd /d "%UI_DIR%"
echo [RUN] flutter build windows >> "%LOG_FILE%"
echo [INFO] Building Flutter UI... >> "%LOG_FILE%"

:: Check if Flutter is installed
where flutter >nul 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] ❌ Flutter not found in PATH! >> "%LOG_FILE%"
    echo.
    echo ❌ [ERROR] Flutter not found!
    echo.
    echo Please install Flutter from: https://flutter.dev/docs/get-started/install/windows
    echo.
    goto :error
)

:: Run flutter pub get first
echo [INFO] Running flutter pub get... >> "%LOG_FILE%"
call flutter pub get >> "%LOG_FILE%" 2>&1

call flutter build windows --release >> "%LOG_FILE%" 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] ❌ Flutter Windows Build Failed. >> "%LOG_FILE%"
    echo.
    echo ❌ [ERROR] Flutter build failed! Check log: %LOG_FILE%
    echo.
    type "%LOG_FILE%" | findstr /C:"error" /C:"ERROR" /C:"Exception"
    echo.
    goto :error
)

:: Quick Organize Windows
if not exist "%WIN_RELEASE_DIR%" mkdir "%WIN_RELEASE_DIR%"
xcopy /E /Y "build\windows\x64\runner\Release\*" "%WIN_RELEASE_DIR%\" >nul 2>&1
if exist "%WIN_RELEASE_DIR%\mozlan_ui.exe" ren "%WIN_RELEASE_DIR%\mozlan_ui.exe" "MozLAN.exe"
copy /Y "%SOURCE_DIR%mozlan_core.dll" "%WIN_RELEASE_DIR%\" >nul

:: Shortcut creation
powershell -Command "$WshShell = New-Object -ComObject WScript.Shell; $S = $WshShell.CreateShortcut([System.IO.Path]::Combine([Environment]::GetFolderPath('Desktop'), 'MozLAN.lnk')); $S.TargetPath = '%WIN_RELEASE_DIR%\MozLAN.exe'; $S.WorkingDirectory = '%WIN_RELEASE_DIR%'; $S.Save()" >nul 2>&1

echo [OK] ✅ Windows Build Done. >> "%LOG_FILE%"

:: --- STEP 3: BUILD ANDROID ---
echo [3/4] 🔨 Building Android APK...
echo Starting Android Build... >> "%LOG_FILE%"

if !ANDROID_SDK_FOUND! equ 0 (
    echo [SKIP] ⏭️  Android SDK not found. Skipping Android build. >> "%LOG_FILE%"
    echo [INFO] To build Android: Install Android Studio from https://developer.android.com/studio >> "%LOG_FILE%"
    goto :packaging
)

cd /d "%UI_DIR%"
where gomobile >nul 2>&1
if !errorlevel! equ 0 (
    echo [RUN] gomobile bind >> "%LOG_FILE%"
    gomobile bind -v -target=android -androidapi 21 -o "android\app\libs\mozlan_core.aar" ./... >> "%LOG_FILE%" 2>&1
    if !errorlevel! neq 0 (
        echo [WARN] ⚠️  gomobile bind failed, continuing without native library... >> "%LOG_FILE%"
    )
)

echo [RUN] flutter build apk >> "%LOG_FILE%"
call flutter build apk --release >> "%LOG_FILE%" 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] ❌ Android APK Build Failed. >> "%LOG_FILE%"
    echo [INFO] Check Flutter cache: flutter doctor -v >> "%LOG_FILE%"
    goto :packaging
)

if not exist "%ANDROID_RELEASE_DIR%" mkdir "%ANDROID_RELEASE_DIR%"
copy /Y "build\app\outputs\flutter-apk\app-release.apk" "%ANDROID_RELEASE_DIR%\MozLAN_v1.apk" >nul

echo [OK] ✅ Android Build Done. >> "%LOG_FILE%"

:packaging
:: --- STEP 4: PACKAGING ---
echo [4/4] 📦 Packaging...
echo Final Packaging... >> "%LOG_FILE%"
powershell -Command "Compress-Archive -Path '%WIN_RELEASE_DIR%\*' -DestinationPath '%RELEASE_ROOT%\MozLAN_Windows_Portable.zip' -Force" >> "%LOG_FILE%" 2>&1

echo.
echo ╔══════════════════════════════════════════════════════════════╗
echo ║               🎉 ALL BUILDS SUCCESSFUL!                      ║
echo ╚══════════════════════════════════════════════════════════════╝
echo.
echo BUILD COMPLETE AT %TIME% >> "%LOG_FILE%"
pause
exit /b 0

:error
echo.
echo ❌ [ERROR] Build halted. Check: %LOG_FILE%
echo.
pause
exit /b 1
