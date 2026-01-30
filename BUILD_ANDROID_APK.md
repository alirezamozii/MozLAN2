# راهنمای ساخت فایل APK برای MozLAN

## پیش‌نیازها

برای ساخت فایل APK اندروید، نیاز به نصب موارد زیر دارید:

### 1. نصب Android Studio

1. از لینک زیر Android Studio را دانلود کنید:
   ```
   https://developer.android.com/studio
   ```

2. Android Studio را نصب کنید

3. Android Studio را باز کنید و SDK Manager را از منوی Tools باز کنید

4. موارد زیر را نصب کنید:
   - Android SDK Platform (حداقل API 21)
   - Android SDK Build-Tools
   - Android SDK Command-line Tools
   - Android SDK Platform-Tools

### 2. تنظیم متغیرهای محیطی

پس از نصب Android Studio، مسیر SDK را به Flutter معرفی کنید:

```cmd
flutter config --android-sdk "C:\Users\[USERNAME]\AppData\Local\Android\Sdk"
```

یا مسیر دقیق SDK را که Android Studio نصب کرده پیدا کنید.

### 3. قبول لایسنس‌های Android

```cmd
flutter doctor --android-licenses
```

همه لایسنس‌ها را با تایپ `y` قبول کنید.

## مراحل ساخت APK

### روش 1: ساخت APK عمومی (Universal APK)

```cmd
cd MozLAN\ui
flutter clean
flutter pub get
flutter build apk --release
```

فایل APK در مسیر زیر ساخته می‌شود:
```
MozLAN\ui\build\app\outputs\flutter-apk\app-release.apk
```

### روش 2: ساخت APK برای هر معماری (کاهش حجم)

```cmd
cd MozLAN\ui
flutter clean
flutter pub get
flutter build apk --release --split-per-abi
```

فایل‌های APK در مسیر زیر ساخته می‌شوند:
```
MozLAN\ui\build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk
MozLAN\ui\build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
MozLAN\ui\build\app\outputs\flutter-apk\app-x86_64-release.apk
```

توصیه: برای اکثر گوشی‌های مدرن از `app-arm64-v8a-release.apk` استفاده کنید.

## نکات مهم

### تغییر Application ID

قبل از ساخت نسخه نهایی، Application ID را تغییر دهید:

فایل: `MozLAN/ui/android/app/build.gradle.kts`

```kotlin
applicationId = "com.mozlan.vpn"  // به جای com.example.mozlan_ui
```

### امضای APK (برای انتشار)

برای انتشار در Google Play یا توزیع عمومی، باید APK را امضا کنید:

1. یک keystore بسازید:
```cmd
keytool -genkey -v -keystore mozlan-release-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias mozlan
```

2. فایل `key.properties` در `MozLAN/ui/android/` بسازید:
```properties
storePassword=<password>
keyPassword=<password>
keyAlias=mozlan
storeFile=<path-to-keystore>/mozlan-release-key.jks
```

3. فایل `build.gradle.kts` را ویرایش کنید و signing config را اضافه کنید.

## عیب‌یابی

### خطای "Unable to locate Android SDK"
- Android Studio را نصب کنید
- `flutter config --android-sdk` را اجرا کنید
- `flutter doctor` را اجرا کنید تا مشکل حل شود

### خطای دانلود از pub-azs.ir
- اتصال اینترنت خود را بررسی کنید
- VPN را خاموش/روشن کنید
- `flutter clean` و دوباره تلاش کنید

### خطای Gradle Build
- Java JDK 17 را نصب کنید
- متغیر محیطی JAVA_HOME را تنظیم کنید

## تست APK

پس از ساخت، APK را روی گوشی خود نصب کنید:

```cmd
adb install MozLAN\ui\build\app\outputs\flutter-apk\app-release.apk
```

یا فایل APK را به گوشی منتقل کرده و مستقیماً نصب کنید.

## حجم فایل

- Universal APK: حدود 40-60 MB
- Split APK (per-abi): حدود 20-30 MB هر کدام

---

**نکته امنیتی**: فایل keystore و key.properties را هرگز در git commit نکنید!
