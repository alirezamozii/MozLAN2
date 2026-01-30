# راهنمای رفع مشکلات MozLAN

## مشکل 1: پورت‌ها مدام عوض میشن ✅ حل شد

**علت**: Reconnection Monitor هر 10 ثانیه چک می‌کرد و وقتی Host بود و peer نداشت، فکر می‌کرد connection قطع شده و دوباره STUN رو صدا میزد که پورت جدید میگرفت.

**راه حل**: کد `reconnection.go` اصلاح شد تا برای Hosting state که منتظر peer هست، reconnect نکنه.

---

## مشکل 2: wintun.dll گم شده ❌ نیاز به دانلود

**علت**: WireGuard برای ساخت TUN device در Windows به wintun.dll نیاز داره.

**راه حل**:

### گام 1: دانلود wintun.dll

```powershell
# دانلود wintun از سایت رسمی
Invoke-WebRequest -Uri "https://www.wintun.net/builds/wintun-0.14.1.zip" -OutFile "wintun.zip"

# استخراج فایل
Expand-Archive -Path "wintun.zip" -DestinationPath "wintun" -Force

# کپی فایل DLL به پوشه اصلی (برای سیستم 64-bit)
Copy-Item "wintun\wintun\bin\amd64\wintun.dll" -Destination "MozLAN\wintun.dll"
Copy-Item "wintun\wintun\bin\amd64\wintun.dll" -Destination "MozLAN\ui\wintun.dll"

# پاک کردن فایل‌های موقت
Remove-Item "wintun.zip"
Remove-Item "wintun" -Recurse
```

یا به صورت دستی:
1. برو به: https://www.wintun.net/
2. دانلود کن: wintun-0.14.1.zip
3. استخراج کن
4. فایل `wintun\bin\amd64\wintun.dll` رو کپی کن به:
   - `MozLAN\wintun.dll`
   - `MozLAN\ui\wintun.dll`
   - `MozLAN\ui\build\windows\x64\runner\Release\wintun.dll`

---

## مشکل 3: نیاز به rebuild کردن DLL

بعد از اصلاح کد، باید DLL رو دوباره build کنی:

### پیش‌نیاز: نصب MinGW-w64

```cmd
# اجرای اسکریپت نصب MinGW
scripts\install_mingw.bat
```

یا دستی از: https://github.com/niXman/mingw-builds-binaries/releases

### Build کردن DLL:

```cmd
# رفتن به پوشه اصلی
cd MozLAN

# Build کردن DLL با MinGW
go build -buildmode=c-shared -o mozlan_core.dll .

# کپی کردن به پوشه UI
copy mozlan_core.dll ui\mozlan_core.dll
copy mozlan_core.h ui\mozlan_core.h
```

---

## مشکل 4: Build کردن Flutter App

بعد از اینکه DLL و wintun.dll آماده شدن:

```cmd
cd ui

# پاک کردن build قبلی
flutter clean

# Build کردن نسخه Release
flutter build windows --release

# اجرای برنامه
.\build\windows\x64\runner\Release\mozlan_ui.exe
```

---

## خلاصه مراحل (به ترتیب):

1. ✅ کد reconnection.go اصلاح شد
2. ⏳ دانلود و کپی wintun.dll
3. ⏳ نصب MinGW-w64 (اگه نداری)
4. ⏳ Build کردن mozlan_core.dll
5. ⏳ Build کردن Flutter app
6. ⏳ تست کردن

---

## تست نهایی:

بعد از build:
1. برنامه رو اجرا کن
2. روی "هاست" کلیک کن
3. باید ظرف 2-5 ثانیه IP و Port نمایش داده بشه
4. IP و Port نباید عوض بشه (KeepAlive داره نگهش میداره)
5. وقتی کسی Join کنه، connection برقرار میشه

---

## نکات مهم:

- **Admin Privileges**: برنامه باید با دسترسی Administrator اجرا بشه (برای ساخت TUN device)
- **Firewall**: ممکنه Windows Firewall بخواد اجازه بده
- **Antivirus**: بعضی آنتی‌ویروس‌ها wintun.dll رو مشکوک می‌بینن، باید exception اضافه کنی

