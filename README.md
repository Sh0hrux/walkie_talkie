# 📻 Ratsiya — Bluetooth Walkie-Talkie

Flutter bilan yozilgan Bluetooth orqali ishlaydigan ratsiya ilovasi.

## 🚀 O'rnatish

### Talablar
- Flutter 3.x va undan yuqori
- Android 6.0+ yoki iOS 13+
- Bluetooth Low Energy (BLE) qo'llab-quvvatlaydigan qurilmalar

### Bosqichlar

```bash
# 1. Bog'liqliklarni o'rnatish
flutter pub get

# 2. Android uchun ishga tushirish
flutter run

# 3. iOS uchun (Mac kerak)
cd ios && pod install && cd ..
flutter run
```

## 📱 Ishlatish

### Telefon 1 — HOST (LAN ochuvchi):
1. Ilovani oching
2. **"LAN OCHISH"** tugmasini bosing
3. Boshqa telefon ulanguncha kuting

### Telefon 2 — CLIENT (Ulnuvchi):
1. Ilovani oching  
2. **"QANALA KIRISH"** tugmasini bosing
3. Ilova avtomatik Host ni topadi va ulanadi

### Gapirish:
- Katta **🎤 tugmani bosib turing** va gaping
- Tugmani qo'yib yuborsangiz — yuborish to'xtaydi
- Bu "Push-to-Talk" (PTT) texnikasi

## 🏗️ Arxitektura

```
lib/
├── main.dart           # Ilova kirish nuqtasi
├── bluetooth_service.dart  # BLE logikasi (Provider)
├── home_screen.dart    # Asosiy navigator
├── role_screen.dart    # Host/Client tanlash
└── walkie_screen.dart  # PTT interfeysi
```

## 📦 Paketlar

| Paket | Maqsad |
|-------|--------|
| `flutter_blue_plus` | BLE skanerlash va ulanish |
| `record` | Mikrofon yozuvi |
| `audioplayers` | Audio ijro |
| `provider` | Holat boshqaruvi |
| `permission_handler` | Ruxsatlar |
| `path_provider` | Vaqtinchalik fayllar |

## ⚠️ Eslatmalar

- Ikki telefon ham **Bluetooth yoqilgan** bo'lishi kerak
- Android da **Location ruxsati** BLE uchun kerak (Android 11 va pastda)
- iOS da qurilmani **jailbreak qilinmagan** bo'lishi kerak
- BLE orqali audio sifati WiFi yoki klassik Bluetooth dan pastroq bo'lishi mumkin

## 🔧 Kengaytirish imkoniyatlari

- **Bir nechta kanal**: UUID ni o'zgartirib turli kanallar yaratish
- **Audio sifat**: Sample rate ni oshirish (16kHz → 44.1kHz)
- **Shifrlash**: Audio ma'lumotlarni AES bilan shifrlash
- **Guruh suhbat**: Bir Host — ko'p Client arxitekturasi
- **Push notifications**: Fon rejimida ishlash

## 📄 Litsenziya

MIT License — erkin foydalaning!
