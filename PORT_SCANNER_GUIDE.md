# 🔍 راهنمای Port Scanner و سیستم Fallback

## 📋 خلاصه
سیستم هوشمند Port Scanner که به صورت خودکار پورت‌های باز رو پیدا می‌کنه و اتصال رو برقرار می‌کنه.

---

## 🎯 ویژگی‌ها

### 1️⃣ سیستم Fallback (خودکار)
وقتی کاربر پورت دستی وارد می‌کنه، سیستم به ترتیب این کارها رو انجام میده:

```
1. امتحان پورت دستی ✅
   ↓ (اگر نشد)
2. اسکن تمام پورت‌های معروف 🔍
   ↓
3. اتصال به اولین پورت باز 🎯
```

### 2️⃣ اسکن دستی (از UI)
کاربر می‌تونه:
- دکمه "اسکن پورت‌ها" رو بزنه
- **اسکن سریع**: فقط پورت‌های پرکاربرد (6 پورت)
- **اسکن کامل**: تمام پورت‌های معروف (22 پورت)
- از لیست پورت‌های باز یکی رو انتخاب کنه

---

## 📦 پورت‌های اسکن شده

### اسکن کامل (22 پورت):
```
53    - DNS
68    - DHCP Client
69    - TFTP
80    - HTTP
111   - RPC
123   - NTP
137   - NetBIOS
161   - SNMP
389   - LDAP
443   - HTTPS
636   - LDAPS
1194  - OpenVPN
1900  - UPnP
2049  - NFS
3389  - RDP
5353  - mDNS/Zeroconf
5900  - VNC
8080  - HTTP Alt
9000  - Various
11211 - Memcache
```

### اسکن سریع (6 پورت):
```
80    - HTTP
443   - HTTPS
1194  - OpenVPN
3389  - RDP
5900  - VNC
8080  - HTTP Alt
```

---

## 🔧 نحوه استفاده

### از کد Go:
```go
// اسکن کامل
scanner := NewPortScanner("185.220.101.50")
results := scanner.ScanAllPorts()
openPorts := scanner.GetOpenPorts()

// اسکن سریع
quickResults := scanner.QuickScan()

// اولین پورت باز
firstPort, err := scanner.GetFirstOpenPort()
```

### از Flutter UI:
```dart
// اسکن کامل
int count = _vpnService.scanPeerPorts("185.220.101.50");

// اسکن سریع
int count = _vpnService.quickScanPorts("185.220.101.50");

// دریافت لیست پورت‌ها
String ports = _vpnService.getOpenPorts("185.220.101.50");
// مثال خروجی: "80,443,8080"
```

---

## 🎨 UI Components

### PortScanDialog
یک Dialog زیبا با:
- ✅ نمایش وضعیت اسکن
- ✅ لیست پورت‌های باز
- ✅ دکمه‌های "اسکن سریع" و "اسکن کامل"
- ✅ انتخاب پورت از لیست

---

## 🚀 مثال کامل

### Manual Mode با Fallback:
```dart
// 1. کاربر IP و پورت رو وارد می‌کنه
manualPeerIPCtrl.text = "185.220.101.50";
manualPeerPortCtrl.text = "51820";

// 2. کلیک روی "اتصال به پیر"
_vpnService.finalizeManual("185.220.101.50", 51820);

// 3. سیستم خودکار:
//    - اول پورت 51820 رو امتحان می‌کنه
//    - اگر نشد، تمام پورت‌ها رو اسکن می‌کنه
//    - به اولین پورت باز وصل میشه
```

### اسکن دستی:
```dart
// 1. کاربر فقط IP رو وارد می‌کنه
manualPeerIPCtrl.text = "185.220.101.50";

// 2. کلیک روی "اسکن پورت‌ها"
showDialog(
  context: context,
  builder: (context) => PortScanDialog(
    peerIP: "185.220.101.50",
    vpnService: _vpnService,
  ),
);

// 3. انتخاب پورت از لیست
// 4. پورت انتخاب شده خودکار در فیلد قرار می‌گیره
```

---

## ⚡ بهینه‌سازی

### اسکن موازی:
- تمام پورت‌ها به صورت **موازی** اسکن میشن
- سرعت بالا (همه پورت‌ها در عرض 2-3 ثانیه)

### Timeout:
- هر پورت: **2 ثانیه** timeout
- اگر پاسخ نداد → "filtered" یا "closed"

### Keep-Alive:
- پورت باز نگه داشته میشه
- NAT mapping حفظ میشه

---

## 📊 خروجی‌ها

### Console Output:
```
[PortScanner] 🔍 شروع اسکن 22 پورت روی 185.220.101.50...
[PortScanner] ✅ پورت 80 باز است!
[PortScanner] ✅ پورت 443 باز است!
[ConnectionManager] ✅ 2 پورت باز پیدا شد: [80 443]

[Manual] 🔌 تلاش برای اتصال به 185.220.101.50:51820...
[Manual] ⚠️ پورت 51820 پاسخ نداد، شروع اسکن پورت‌ها...
[Manual] 🔍 2 پورت باز پیدا شد، در حال امتحان...
[Manual] 🔌 تلاش اتصال به پورت 80...
[Manual] ✅ اتصال موفق به پورت 80!
```

---

## 🛠️ فایل‌های مرتبط

```
MozLAN/
├── core/
│   ├── port_scanner.go          # اسکنر اصلی
│   └── connection_manager.go    # سیستم Fallback
├── main.go                       # C Export Functions
├── ui/lib/
│   ├── services/
│   │   └── vpn_service.dart     # FFI Bindings
│   ├── widgets/
│   │   └── port_scan_dialog.dart # UI Dialog
│   └── screens/
│       └── dashboard.dart        # دکمه اسکن
└── PORT_SCANNER_GUIDE.md        # این فایل
```

---

## 🎉 مزایا

✅ **خودکار**: نیازی به وارد کردن پورت نیست  
✅ **هوشمند**: اول پورت دستی، بعد اسکن  
✅ **سریع**: اسکن موازی در 2-3 ثانیه  
✅ **کاربرپسند**: UI زیبا و ساده  
✅ **قابل اعتماد**: Fallback در صورت خطا  

---

## 📝 نکات مهم

1. **اسکن سریع** برای استفاده روزمره کافیه
2. **اسکن کامل** برای شبکه‌های پیچیده
3. سیستم **Fallback** همیشه فعاله
4. پورت‌های باز **به ترتیب** امتحان میشن

---

**ساخته شده با ❤️ برای MozLAN**
