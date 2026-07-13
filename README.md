# 📦 LogiTrack

**LogiTrack** adalah aplikasi mobile tracking pengiriman yang dibangun menggunakan Flutter. Aplikasi ini dirancang untuk memudahkan pengelolaan dan pemantauan tugas pengiriman dengan integrasi Firebase dan fitur-fitur modern.

## ✨ Fitur Utama

- 🔐 **Autentikasi Pengguna** - Login dan registrasi dengan Firebase Authentication
- 📱 **Dashboard Interaktif** - Tampilan daftar tugas pengiriman yang mudah diakses
- 📷 **QR Code Scanner** - Scan QR code untuk verifikasi pengiriman
- 📍 **Location Tracking** - Pelacakan lokasi real-time menggunakan Geolocator
- ☁️ **Cloud Firestore** - Sinkronisasi data secara real-time
- 🌐 **API Integration** - Integrasi dengan REST API untuk data pengiriman
- 🎨 **Material Design 3** - UI modern dengan tema yang konsisten
- 📊 **State Management** - Menggunakan Provider untuk manajemen state yang efisien

## 🛠️ Teknologi yang Digunakan

- **Flutter SDK** ^3.11.4
- **Firebase Core** ^4.11.0
- **Firebase Auth** ^6.5.4
- **Cloud Firestore** ^6.6.0
- **Firebase Storage** 13.4.3
- **Mobile Scanner** ^6.0.2 (QR Scanner)
- **Geolocator** ^12.0.0
- **Provider** ^6.1.5+1
- **HTTP** ^1.2.1
- **Google Fonts** ^8.1.0

## 📋 Prasyarat

Sebelum menjalankan aplikasi ini, pastikan Anda telah menginstall:

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (versi 3.11.4 atau lebih tinggi)
- [Android Studio](https://developer.android.com/studio) atau [Visual Studio Code](https://code.visualstudio.com/)
- [Firebase Project](https://console.firebase.google.com/) yang telah dikonfigurasi
- Android SDK atau iOS Simulator

## 🚀 Instalasi

1. **Clone repository ini**
   ```bash
   git clone https://github.com/mangrusdi/Logitrack.git
   cd Logitrack
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Konfigurasi Firebase**
   - Pastikan file `google-services.json` (Android) sudah ada di `android/app/`
   - Pastikan file `GoogleService-Info.plist` (iOS) sudah ada di `ios/Runner/`
   - File `firebase_options.dart` sudah ada di `lib/`

4. **Jalankan aplikasi**
   ```bash
   flutter run
   ```

## 📱 Struktur Project

```
lib/
├── main.dart                           # Entry point aplikasi
├── auth_gate.dart                      # Authentication gateway
├── auth_service.dart                   # Service untuk autentikasi
├── login_page.dart                     # Halaman login
├── register_page.dart                  # Halaman registrasi
├── dashboard_page.dart                 # Halaman dashboard utama
├── delivery_detail_page.dart           # Detail tugas pengiriman
├── delivery_task_model.dart            # Model data tugas pengiriman
├── qr_scanner_page.dart                # Halaman QR scanner
├── location_service.dart               # Service untuk lokasi
├── api_service.dart                    # Service untuk API integration
├── firebase_options.dart               # Konfigurasi Firebase
└── providers/
    └── delivery_task_provider.dart     # State management dengan Provider
```

## 🎨 Fitur UI/UX

- **Material Design 3** dengan color scheme modern
- **Google Fonts (Poppins)** untuk typography yang clean
- **Responsive Design** yang optimal untuk berbagai ukuran layar
- **Smooth Animations** untuk pengalaman pengguna yang lebih baik
- **Card-based Layout** untuk tampilan yang terstruktur

## 🔧 Konfigurasi

### Firebase Setup

1. Buat project baru di [Firebase Console](https://console.firebase.google.com/)
2. Aktifkan **Authentication** (Email/Password)
3. Aktifkan **Cloud Firestore**
4. Aktifkan **Firebase Storage**
5. Download dan tambahkan file konfigurasi:
   - `google-services.json` untuk Android
   - `GoogleService-Info.plist` untuk iOS

### Permissions

Aplikasi ini memerlukan permission berikut:

**Android** (`android/app/src/main/AndroidManifest.xml`):
- `INTERNET`
- `ACCESS_FINE_LOCATION`
- `ACCESS_COARSE_LOCATION`
- `CAMERA`

**iOS** (`ios/Runner/Info.plist`):
- `NSLocationWhenInUseUsageDescription`
- `NSCameraUsageDescription`

## 📝 Cara Penggunaan

1. **Register/Login** - Buat akun baru atau login dengan akun yang sudah ada
2. **Dashboard** - Lihat daftar tugas pengiriman yang tersedia
3. **Scan QR** - Gunakan fitur QR scanner untuk verifikasi pengiriman
4. **Detail Pengiriman** - Klik pada item untuk melihat detail lengkap
5. **Track Location** - Sistem akan melacak lokasi Anda secara otomatis

## 🤝 Kontribusi

Kontribusi, issues, dan feature requests sangat diterima!

## 👨‍💻 Developer

Dikembangkan oleh **mangrusdi**

## 📄 Lisensi

Project ini dibuat untuk keperluan pembelajaran dan pengembangan.

## 📞 Kontak

Jika ada pertanyaan atau saran, silakan buat issue di repository ini.

---

⭐ Jangan lupa untuk memberikan star jika project ini bermanfaat!
