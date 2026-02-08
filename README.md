# 🎮 MozLAN (موزلان)

<div align="center">

![MozLAN Logo](https://img.shields.io/badge/MOZLAN-FFD600?style=for-the-badge&logo=data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIyNCIgaGVpZ2h0PSIyNCIgdmlld0JveD0iMCAwIDI0IDI0IiBmaWxsPSJub25lIiBzdHJva2U9IiMwMDAiIHN0cm9rZS13aWR0aD0iMiI+PHBhdGggZD0iTTEyIDJMMiAyMmgyMHoiLz48L3N2Zz4=&logoColor=black)

**اتصال امن گیمینگ | Secure Gaming Connection**

[![Go Version](https://img.shields.io/badge/Go-1.21+-00ADD8?style=flat-square&logo=go)](https://go.dev)
[![Flutter Version](https://img.shields.io/badge/Flutter-3.16+-02569B?style=flat-square&logo=flutter)](https://flutter.dev)
[![License](https://img.shields.io/badge/License-MIT-green?style=flat-square)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Windows%20|%20Android-blue?style=flat-square)](releases)

</div>

---

## 📖 معرفی | About

**MozLAN** یک ابزار اتصال نظیر-به-نظیر (P2P) اختصاصی برای گیمرهاست که بدون نیاز به سرور مرکزی، یک **شبکه مجازی امن** و **پرسرعت** (شبیه شبکه محلی LAN) بین شما و دوستانتان ایجاد می‌کند.

MozLAN is a dedicated peer-to-peer (P2P) connection tool for gamers that creates a **secure, high-speed virtual network** (like a local LAN) between you and your friends without the need for a central server.

---

## ✨ ویژگی‌ها | Features

<table>
<tr>
<td>

### 🌐 بدون سرور (P2P)
اتصال **مستقیم** بدون واسطه = **کمترین پینگ ممکن**

### 🇮🇷 اینترنت ملی (Manual Mode)
حالت اتصال دستی برای زمان‌هایی که اینترنت محدود یا قطع است

### 🔐 رمزنگاری کامل (AES-256)
تمام ارتباطات با استاندارد **AES-256-GCM** محافظت می‌شود

</td>
<td>

### 🎨 طراحی صنعتی (Industrial Design)
رابط کاربری زیبا با تم **زرد الکتریک** و **مشکی مات**

### 🎮 سازگار با همه بازی‌ها
یک آداپتور شبکه مجازی می‌سازد که برای **همه** بازی‌ها و برنامه‌ها شناخته می‌شود

### 🔄 اتصال مجدد هوشمند
تشخیص خودکار تغییر شبکه (WiFi/LTE) و اتصال مجدد

</td>
</tr>
</table>

---

## 📸 تصاویر | Screenshots

<div align="center">

| صفحه اصلی | اتصال موفق |
|:---:|:---:|
| 🖼️ Dashboard | 🖼️ Connected |

</div>

---

## 🚀 شروع سریع | Quick Start

### پیش‌نیازها | Prerequisites

- ✅ سیستم عامل **ویندوز ۱۰/۱۱** (۶۴ بیت)
- ✅ [Wintun Driver](https://www.wintun.net/) (معمولاً برنامه خودش نصب می‌کند)
- ✅ دسترسی **Administrator** (فقط در اولین اجرا)

---

### 📥 نصب و اجرا | Installation

<details>
<summary><b>💿 روش ۱: دانلود آماده (پیشنهادی)</b></summary>

1. از بخش [Releases](../../releases) آخرین نسخه را دانلود کنید
2. فایل `MozLAN.exe` را اجرا کنید
3. در اولین اجرا مجوز Administrator بدهید

</details>

<details>
<summary><b>🔧 روش ۲: Build از سورس</b></summary>

```bash
# پیش‌نیاز: Go 1.21+, Flutter 3.16+

# Clone پروژه
git clone https://github.com/yourusername/MozLAN.git
cd MozLAN

# Build هسته Go (اندروید)
powershell scripts/build_android_libs.ps1

# Build هسته Go (ویندوز)
powershell scripts/build_windows_libs.ps1

# اجرای Flutter (اندروید)
cd ui
flutter build apk --release

# اجرای Flutter (ویندوز)
cd ui
flutter run -d windows
```

</details>

---

## 🎯 نحوه استفاده | Usage

### روش ۱: اتصال سریع (Auto Mode) 🌍

```
استفاده در اینترنت آزاد (بین‌المللی)
```

| مرحله | میزبان (Host) | مهمان (Join) |
|:----:|:-------------|:-------------|
| 1️⃣ | دکمه **میزبان** را بزنید | دکمه **اتصال** را بزنید |
| 2️⃣ | کد ۴ رقمی نمایش داده می‌شود | کد را از دوست بگیرید |
| 3️⃣ | کد را به دوست بدهید | کد را وارد کنید |
| 4️⃣ | ⚡ اتصال برقرار! | ⚡ اتصال برقرار! |

---

### روش ۲: اتصال دستی (Manual Mode) 🇮🇷

```
استفاده در اینترنت ملی یا شرایط محدود
```

| مرحله | هر دو نفر |
|:----:|:----------|
| 1️⃣ | روی `اتصال دستی (اینترنت ملی)` کلیک کنید |
| 2️⃣ | آی‌پی و پورت خود را می‌بینید (مثلاً `5.200.x.x:51820`) |
| 3️⃣ | آی‌پی را از دوست بگیرید و در کادر مقابل وارد کنید |
| 4️⃣ | دکمه **اتصال به دوست** را بزنید |
| 5️⃣ | ⚡ تمام! |

---

## 🏗️ معماری | Architecture

```
MozLAN/
├── 🔧 core/                 # هسته Go
│   ├── connection_manager.go   # مدیریت اتصال
│   ├── encryption.go           # رمزنگاری AES-256
│   ├── keepalive.go           # Keep-Alive و Roaming Detection
│   ├── signaling.go           # سیگنالینگ MQTT
│   ├── stun_helper.go         # NAT Traversal با STUN
│   └── traffic_monitor.go     # مانیتورینگ ترافیک
│
├── 🎨 ui/                   # رابط کاربری Flutter
│   └── lib/
│       ├── core/              # Theme و Design System
│       ├── screens/           # صفحات
│       ├── services/          # سرویس‌ها (FFI)
│       └── widgets/           # ویجت‌های سفارشی
│
├── 📜 scripts/              # اسکریپت‌های Build
│   ├── build.bat              # Windows Build
│   └── build_android.bat      # Android Build (با gomobile)
│
└── 📄 main.go              # نقطه ورود C Exports (DLL)
```

---

## 🔧 تکنولوژی‌ها | Tech Stack

<div align="center">

| بخش | تکنولوژی |
|:---:|:---------|
| **🔧 Core Engine** | Go + WireGuard + STUN (pion) |
| **🎨 UI/UX** | Flutter + Material 3 + Glassmorphism |
| **🔐 Security** | AES-256-GCM + TLS 1.3 |
| **📡 Signaling** | MQTT (Multi-Broker Failover) |
| **🌐 NAT Traversal** | STUN + UDP Hole Punching |

</div>

---

## 🛡️ امنیت | Security

- ✅ **End-to-End Encryption:** تمام داده‌ها با AES-256-GCM رمزنگاری می‌شود
- ✅ **TLS 1.3:** ارتباط امن با سرورهای سیگنالینگ
- ✅ **No Central Server:** داده‌های شما از سرور مرکزی عبور نمی‌کند
- ✅ **Open Source:** کد کاملاً قابل بررسی است

---

## 📋 وضعیت پروژه | Project Status

### ✅ فازهای تکمیل شده

- [x] **فاز ۱:** زیرساخت و معماری (Go Core)
- [x] **فاز ۲:** رابط کاربری (Flutter UI)  
- [x] **فاز ۳:** یکپارچه‌سازی و تست
- [x] **فاز ۴:** صیقل نهایی و انتشار

### 🚀 ویژگی‌های آینده

- [ ] پشتیبانی از macOS
- [ ] پشتیبانی از Linux
- [ ] Voice Chat داخلی
- [ ] انتقال فایل P2P

---

## 🤝 مشارکت | Contributing

مشارکت شما در پروژه باعث خوشحالی ماست! 💛

1. پروژه را Fork کنید
2. یک Branch جدید بسازید (`git checkout -b feature/amazing-feature`)
3. تغییرات را Commit کنید (`git commit -m 'Add: amazing feature'`)
4. به Branch خود Push کنید (`git push origin feature/amazing-feature`)
5. یک Pull Request باز کنید

---

## 📄 مجوز | License

این پروژه تحت مجوز **MIT** منتشر شده است. برای جزئیات بیشتر فایل [LICENSE](LICENSE) را ببینید.

---

<div align="center">

**ساخته شده با ❤️ توسط تیم MozLAN**

[⬆ بازگشت به بالا](#-mozlan-موزلان)

</div>
