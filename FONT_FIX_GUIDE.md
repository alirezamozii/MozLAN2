# راهنمای حل مشکل فونت فارسی

## مشکل: همه متن‌های فارسی علامت سوال (?) نمایش داده میشن

### علت:
وقتی Flutter app رو build می‌کنی، گاهی فونت‌های فارسی به درستی در پوشه build کپی نمیشن.

---

## راه حل 1: استفاده از اسکریپت خودکار (پیشنهادی) ✅

### گام 1: Build کامل با فونت‌ها
```cmd
cd MozLAN\scripts
rebuild_all.bat
```

این اسکریپت:
- Go DLL رو build می‌کنه
- Flutter app رو build می‌کنه
- **خودکار فونت‌ها رو کپی می‌کنه**

### گام 2: فقط Flutter رو rebuild کن (بدون Go)
```cmd
cd MozLAN\scripts
build_flutter_only.bat
```

---

## راه حل 2: کپی دستی فونت‌ها

اگه قبلاً build کردی و فقط میخوای فونت‌ها رو اضافه کنی:

```cmd
cd MozLAN\scripts
fix_fonts.bat
```

این اسکریپت فونت‌ها رو از `ui\assets\fonts\` به `ui\build\windows\x64\runner\Release\data\flutter_assets\` کپی می‌کنه.

---

## راه حل 3: کپی کاملاً دستی

اگه اسکریپت‌ها کار نکردن:

1. برو به: `MozLAN\ui\assets\fonts\`
2. فایل‌های زیر رو پیدا کن:
   - `Vazirmatn-Regular.ttf`
   - `Vazirmatn-Bold.ttf`

3. کپی کن به:
   ```
   MozLAN\ui\build\windows\x64\runner\Release\data\flutter_assets\fonts\
   ```

4. همچنین کپی کن به:
   ```
   MozLAN\ui\build\windows\x64\runner\Release\data\flutter_assets\assets\fonts\
   ```

---

## تست کردن:

بعد از کپی فونت‌ها:

```cmd
cd MozLAN\ui\build\windows\x64\runner\Release
mozlan_ui.exe
```

حالا باید همه متن‌های فارسی درست نمایش داده بشن! ✅

---

## نکات مهم:

⚠️ **هر بار که Flutter رو rebuild می‌کنی، باید فونت‌ها رو دوباره کپی کنی**

💡 **راه حل دائمی**: از اسکریپت‌های ما استفاده کن که خودکار این کار رو انجام میدن:
- `rebuild_all.bat` - برای build کامل
- `build_flutter_only.bat` - برای فقط Flutter
- `fix_fonts.bat` - برای فقط کپی فونت‌ها

---

## اگه هنوز مشکل داری:

### چک کن که فونت‌ها موجودن:
```cmd
dir MozLAN\ui\assets\fonts\
```

باید ببینی:
- Vazirmatn-Regular.ttf
- Vazirmatn-Bold.ttf

### چک کن که در build کپی شدن:
```cmd
dir MozLAN\ui\build\windows\x64\runner\Release\data\flutter_assets\fonts\
```

باید همون فایل‌ها رو ببینی.

---

## فونت‌های جایگزین (اگه Vazirmatn نداری):

اگه فونت Vazirmatn رو نداری، می‌تونی از فونت‌های زیر استفاده کنی:

1. **Vazirmatn** (پیشنهادی): https://github.com/rastikerdar/vazirmatn
2. **Sahel**: https://github.com/rastikerdar/sahel-font
3. **Samim**: https://github.com/rastikerdar/samim-font
4. **Shabnam**: https://github.com/rastikerdar/shabnam-font

بعد از دانلود:
1. فایل‌های `.ttf` رو در `MozLAN\ui\assets\fonts\` قرار بده
2. `pubspec.yaml` رو ویرایش کن و نام فونت رو عوض کن
3. `theme.dart` رو ویرایش کن و `fontFamily` رو عوض کن
4. دوباره build کن

