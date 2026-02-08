# MozLAN Android Build Instructions

## Prerequisites
1. **Android SDK** and **NDK** installed (via Android Studio).
2. **Flutter SDK** installed.
3. **Go** installed (1.20+).

## Validating Environment
Ensure `scripts/build_android_libs.ps1` runs successfully. This script:
- Finds your NDK installation automatically.
- Compiles the Go core (`mozlan_core`) into `.so` shared libraries.
- Places them in `ui/android/app/src/main/jniLibs/` for `arm64-v8a`, `armeabi-v7a`, and `x86_64` (emulator).

## Building APK
 Run the following commands:
```powershell
cd ui
flutter clean
flutter pub get
flutter build apk --release
```

## Troubleshooting
- **Network Issues**: If gradle fails to resolve dependencies like `flutter_embedding_release`, check your VPN connection as strict firewalls (e.g. in Iran) may block Google's servers. You may need to configure a proxy or a working mirror.
- **NDK Not Found**: Install NDK via Android Studio > SDK Manager > SDK Tools > "NDK (Side by side)".
