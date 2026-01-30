# خلاصه تغییرات MozLAN

## تاریخ: 2026-01-31

### مشکلات حل شده:

#### 1. ✅ پورت‌ها مدام عوض میشدن (FIXED)

**مشکل**: 
- وقتی Host بود و منتظر Join بود، Reconnection Monitor هر 10 ثانیه چک می‌کرد
- چون peer نداشت، فکر می‌کرد connection قطع شده
- دوباره STUN رو صدا میزد و پورت جدید میگرفت
- نتیجه: پورت از 59583 به 56007 و بعد به 59594 عوض میشد

**راه حل**:
- فایل: `MozLAN/core/reconnection.go`
- تغییر: Reconnection Monitor حالا برای Hosting state فقط چک می‌کنه که device هنوز up هست
- دیگه reconnect نمی‌کنه فقط به خاطر اینکه peer نداره

---

#### 2. ✅ IP/Port در Join نمایش داده نمیشد (FIXED)

**مشکل**:
- فقط در Host حالت، IP/Port نمایش داده میشد
- در Join حالت، کاربر نمی‌دونست IP/Port خودش چیه

**راه حل**:
- فایل: `MozLAN/ui/lib/screens/dashboard.dart`
- تغییرات:
  1. در `_startJoining()`: polling اضافه شد (مثل `_startHosting`)
  2. در `_confirmJoin()`: بعد از join، دوباره polling میشه
  3. در `_buildJoiningView()`: نمایش IP/Port اضافه شد (زیر کد اتاق)

---

### فایل‌های تغییر یافته:

1. **MozLAN/core/reconnection.go**
   - خط 18-42: منطق reconnection برای Hosting و Connected جدا شد
   - Host دیگه فقط به خاطر نداشتن peer reconnect نمی‌کنه

2. **MozLAN/ui/lib/screens/dashboard.dart**
   - `_startJoining()`: polling برای گرفتن IP/Port اضافه شد
   - `_confirmJoin()`: polling بعد از join اضافه شد
   - `_buildJoiningView()`: نمایش IP/Port اضافه شد

---

#### 3. ✅ مشکل فونت فارسی (علامت سوال) حل شد (FIXED)

**مشکل**:
- وقتی برنامه رو اول بار build می‌کردی، همه متن‌های فارسی به جای حروف، علامت سوال (?) نمایش داده میشد
- فونت‌های Vazirmatn در build نهایی کپی نمیشدن

**راه حل**:
- اسکریپت `fix_fonts.bat` ساخته شد که خودکار فونت‌ها رو کپی می‌کنه
- اسکریپت‌های `rebuild_all.bat` و `build_flutter_only.bat` حالا خودکار فونت‌ها رو کپی می‌کنن
- راهنمای کامل در `FONT_FIX_GUIDE.md` نوشته شد

---

### فایل‌های جدید ایجاد شده:

1. **MozLAN/FIX_GUIDE.md** - راهنمای کامل رفع مشکلات
2. **MozLAN/FONT_FIX_GUIDE.md** - راهنمای حل مشکل فونت فارسی
3. **MozLAN/scripts/download_wintun.bat** - دانلود خودکار wintun.dll
4. **MozLAN/scripts/rebuild_all.bat** - rebuild کامل پروژه (با fix فونت)
5. **MozLAN/scripts/build_flutter_only.bat** - rebuild فقط Flutter (با fix فونت)
6. **MozLAN/scripts/fix_fonts.bat** - کپی خودکار فونت‌های فارسی
7. **MozLAN/scripts/quick_test.bat** - rebuild سریع فقط DLL

---

### مراحل بعدی برای کاربر:

#### گام 1: دانلود wintun.dll (اگر نداری)
```cmd
cd MozLAN\scripts
download_wintun.bat
```

#### گام 2: Rebuild کردن Go DLL
```cmd
cd MozLAN
go build -buildmode=c-shared -o mozlan_core.dll .
copy mozlan_core.dll ui\mozlan_core.dll
```

#### گام 3: Rebuild کردن Flutter App
```cmd
cd ui
flutter clean
flutter build windows --release
```

#### گام 4: تست
```cmd
cd build\windows\x64\runner\Release
mozlan_ui.exe
```

---

### نتیجه انتظاری:

✅ **Host Mode**:
- وقتی روی "میزبان" کلیک می‌کنی
- ظرف 2-5 ثانیه IP:Port نمایش داده میشه
- IP:Port ثابت می‌مونه (عوض نمیشه)
- KeepAlive داره پورت رو نگه میداره

✅ **Join Mode**:
- وقتی روی "اتصال" کلیک می‌کنی
- ظرف 2-5 ثانیه IP:Port خودت نمایش داده میشه
- می‌تونی کد اتاق رو وارد کنی
- IP:Port ثابت می‌مونه

✅ **Manual Mode**:
- مثل قبل کار می‌کنه
- IP:Port نمایش داده میشه و ثابت می‌مونه

---

### نکات مهم:

⚠️ **wintun.dll**: بدون این فایل، TUN device ساخته نمیشه
⚠️ **Admin Rights**: برنامه باید با Administrator اجرا بشه
⚠️ **MinGW**: برای build کردن DLL لازمه

