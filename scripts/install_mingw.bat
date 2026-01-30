@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul 2>&1

echo ╔══════════════════════════════════════════════════════════════╗
echo ║         MinGW-w64 Installation Script for MozLAN             ║
echo ╚══════════════════════════════════════════════════════════════╝
echo.

:: Check if MinGW is already installed
where gcc >nul 2>&1
if !errorlevel! equ 0 (
    echo ✅ GCC is already installed!
    gcc --version
    echo.
    echo Press any key to continue...
    pause >nul
    exit /b 0
)

echo ⚠️  GCC not found in PATH. Installing MinGW-w64...
echo.

:: Check for winget (Windows Package Manager)
where winget >nul 2>&1
if !errorlevel! equ 0 (
    echo 📦 Installing MinGW-w64 using winget...
    winget install -e --id=MSYS2.MSYS2
    if !errorlevel! equ 0 (
        echo.
        echo ✅ MSYS2 installed successfully!
        echo.
        echo 🔧 Now installing MinGW-w64 toolchain...
        C:\msys64\usr\bin\bash.exe -lc "pacman -Syu --noconfirm"
        C:\msys64\usr\bin\bash.exe -lc "pacman -S --noconfirm mingw-w64-x86_64-toolchain"
        
        echo.
        echo ✅ MinGW-w64 installed successfully!
        echo.
        echo 📝 Adding to PATH...
        setx PATH "%PATH%;C:\msys64\mingw64\bin" /M
        
        echo.
        echo ✅ Installation complete!
        echo.
        echo ⚠️  IMPORTANT: Please restart your terminal/IDE for changes to take effect.
        echo.
        pause
        exit /b 0
    )
)

:: Manual installation instructions
echo.
echo ❌ Automatic installation failed or winget not available.
echo.
echo 📋 Please install MinGW-w64 manually:
echo.
echo Option 1 - MSYS2 (Recommended):
echo   1. Download from: https://www.msys2.org/
echo   2. Install to C:\msys64
echo   3. Open MSYS2 terminal and run:
echo      pacman -Syu
echo      pacman -S mingw-w64-x86_64-toolchain
echo   4. Add C:\msys64\mingw64\bin to your PATH
echo.
echo Option 2 - WinLibs:
echo   1. Download from: https://winlibs.com/
echo   2. Extract to C:\mingw64
echo   3. Add C:\mingw64\bin to your PATH
echo.
echo Option 3 - TDM-GCC:
echo   1. Download from: https://jmeubank.github.io/tdm-gcc/
echo   2. Install and add to PATH
echo.
pause
exit /b 1
