# 🛠️ MozLAN Build Scripts

این پوشه شامل اسکریپت‌های مختلف برای ساخت و مدیریت پروژه MozLAN است.

## 📜 فهرست اسکریپت‌ها

### 🔍 `check_environment.bat`
بررسی محیط توسعه و نمایش وضعیت ابزارهای نصب شده.

**استفاده:**
```batch
check_environment.bat
```

**بررسی می‌کند:**
- ✅ Go
- ✅ GCC (MinGW)
- ✅ Flutter
- ⚠️ Git (اختیاری)
- ⚠️ Android SDK (اختیاری)

---

### 🔧 `install_mingw.bat`
نصب خودکار MinGW-w64