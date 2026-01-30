@echo off
echo ========================================
echo   Fix Persian Fonts in Build
echo ========================================
echo.

if not exist "..\ui\build\windows\x64\runner\Release\" (
    echo ERROR: Release build not found!
    echo Please build the app first: flutter build windows --release
    pause
    exit /b 1
)

echo [1/3] Creating data/flutter_assets/fonts directory...
if not exist "..\ui\build\windows\x64\runner\Release\data\flutter_assets\fonts\" (
    mkdir "..\ui\build\windows\x64\runner\Release\data\flutter_assets\fonts\"
)

echo [2/3] Copying Vazirmatn fonts...
copy /Y "..\ui\assets\fonts\Vazirmatn-Regular.ttf" "..\ui\build\windows\x64\runner\Release\data\flutter_assets\fonts\Vazirmatn-Regular.ttf"
copy /Y "..\ui\assets\fonts\Vazirmatn-Bold.ttf" "..\ui\build\windows\x64\runner\Release\data\flutter_assets\fonts\Vazirmatn-Bold.ttf"

echo [3/3] Copying to assets folder as well...
if not exist "..\ui\build\windows\x64\runner\Release\data\flutter_assets\assets\fonts\" (
    mkdir "..\ui\build\windows\x64\runner\Release\data\flutter_assets\assets\fonts\"
)
copy /Y "..\ui\assets\fonts\Vazirmatn-Regular.ttf" "..\ui\build\windows\x64\runner\Release\data\flutter_assets\assets\fonts\Vazirmatn-Regular.ttf"
copy /Y "..\ui\assets\fonts\Vazirmatn-Bold.ttf" "..\ui\build\windows\x64\runner\Release\data\flutter_assets\assets\fonts\Vazirmatn-Bold.ttf"

echo.
echo ========================================
echo   Fonts Fixed!
echo ========================================
echo.
echo Persian text should now display correctly
echo Run the app: ui\build\windows\x64\runner\Release\mozlan_ui.exe
echo.
pause
