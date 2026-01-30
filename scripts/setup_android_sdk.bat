@echo off
chcp 65001 >nul
echo ========================================
echo راهنمای نصب Android SDK
echo ========================================
echo.
echo Android Studio شما نصب است اما SDK نصب نشده.
echo.
echo لطفاً مراحل زیر را دنبال کنید:
echo.
echo 1. Android Studio را باز کنید:
echo    "C:\Program Files\Android\Android Studio\bin\studio64.exe"
echo.
echo 2. از منوی بالا More Actions یا Configure را انتخاب کنید
echo.
echo 3. SDK Manager را باز کنید
echo.
echo 4. در تب SDK Platforms موارد زیر را نصب کنید:
echo    - Android 13.0 (Tiramisu) یا بالاتر
echo    - Android SDK Platform 33 یا بالاتر
echo.
echo 5. در تب SDK Tools موارد زیر را نصب کنید:
echo    ✓ Android SDK Build-Tools
echo    ✓ Android SDK Command-line Tools
echo    ✓ Android SDK Platform-Tools
echo    ✓ Android Emulator (اختیاری)
echo.
echo 6. روی Apply کلیک کنید و منتظر بمانید تا نصب کامل شود
echo.
echo 7. پس از نصب، این اسکریپت را دوباره اجرا کنید:
echo    scripts\build_android_apk.bat
echo.
echo ========================================
pause
