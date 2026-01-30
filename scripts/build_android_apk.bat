@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

echo ========================================
echo ساخت فایل APK برای MozLAN
echo ========================================
echo.

cd /d "%~dp0.."

:: بررسی وجود Flutter
where flutter >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ خطا: Flutter یافت نشد!
    echo لطفاً Flutter را نصب کنید.
    pause
    exit /b 1
)

echo ✓ Flutter یافت شد
echo.

:: بررسی وجود Android SDK
flutter doctor | findstr /C:"Android toolchain" | findstr /C:"[X]" >nul
if %errorlevel% equ 0 (
    echo ❌ خطا: Android SDK یافت نشد!
    echo.
    echo لطفاً ابتدا Android SDK را نصب کنید:
    echo اجرا کنید: scripts\setup_android_sdk.bat
    echo.
    pause
    exit /b 1
)

echo ✓ Android SDK یافت شد
echo.

:: رفتن به پوشه UI
cd ui
if %errorlevel% neq 0 (
    echo ❌ خطا: پوشه ui یافت نشد!
    pause
    exit /b 1
)

echo 📦 در حال پاک‌سازی پروژه...
call flutter clean
if %errorlevel% neq 0 (
    echo ❌ خطا در flutter clean
    pause
    exit /b 1
)

echo.
echo 📥 در حال دریافت وابستگی‌ها...
call flutter pub get
if %errorlevel% neq 0 (
    echo ❌ خطا در flutter pub get
    pause
    exit /b 1
)

echo.
echo 🔨 در حال ساخت APK...
echo این ممکن است چند دقیقه طول بکشد...
echo.

call flutter build apk --release --split-per-abi
if %errorlevel% neq 0 (
    echo.
    echo ❌ خطا در ساخت APK
    echo.
    echo در حال تلاش برای ساخت Universal APK...
    call flutter build apk --release
    if %errorlevel% neq 0 (
        echo ❌ ساخت APK با شکست مواجه شد
        pause
        exit /b 1
    )
)

echo.
echo ========================================
echo ✅ ساخت APK با موفقیت انجام شد!
echo ========================================
echo.
echo فایل‌های APK در مسیر زیر قرار دارند:
echo.

if exist "build\app\outputs\flutter-apk\app-arm64-v8a-release.apk" (
    echo ✓ build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
    for %%A in ("build\app\outputs\flutter-apk\app-arm64-v8a-release.apk") do echo   حجم: %%~zA بایت
)

if exist "build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk" (
    echo ✓ build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk
    for %%A in ("build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk") do echo   حجم: %%~zA بایت
)

if exist "build\app\outputs\flutter-apk\app-x86_64-release.apk" (
    echo ✓ build\app\outputs\flutter-apk\app-x86_64-release.apk
    for %%A in ("build\app\outputs\flutter-apk\app-x86_64-release.apk") do echo   حجم: %%~zA بایت
)

if exist "build\app\outputs\flutter-apk\app-release.apk" (
    echo ✓ build\app\outputs\flutter-apk\app-release.apk
    for %%A in ("build\app\outputs\flutter-apk\app-release.apk") do echo   حجم: %%~zA بایت
)

echo.
echo 📱 برای نصب روی گوشی:
echo    1. فایل APK را به گوشی منتقل کنید
echo    2. روی فایل کلیک کنید و نصب را تأیید کنید
echo.
echo یا از ADB استفاده کنید:
echo    adb install build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
echo.
echo ========================================

:: کپی فایل‌ها به پوشه Release
if not exist "..\MozLAN_Final_Release\Android" mkdir "..\MozLAN_Final_Release\Android"

if exist "build\app\outputs\flutter-apk\app-arm64-v8a-release.apk" (
    copy /Y "build\app\outputs\flutter-apk\app-arm64-v8a-release.apk" "..\MozLAN_Final_Release\Android\" >nul
    echo ✓ فایل APK به MozLAN_Final_Release\Android کپی شد
)

if exist "build\app\outputs\flutter-apk\app-release.apk" (
    copy /Y "build\app\outputs\flutter-apk\app-release.apk" "..\MozLAN_Final_Release\Android\" >nul
    echo ✓ فایل APK به MozLAN_Final_Release\Android کپی شد
)

echo.
pause
