# Panduan Perbaikan Front End + Persiapan Firebase (myMindSpace)

## A. Penyebab error "Failed to compile application"

Log di terminal menunjukkan dua class `TextTheme` berbeda:

- `package:material_ui/src/text_theme.dart` (dikembalikan oleh `google_fonts` 9.x)
- `package:flutter/src/material/text_theme.dart` (diminta oleh `ThemeData` dari `package:flutter/material.dart`)

Di Flutter 3.47+ library Material dipindah ke package `material_ui`. `google_fonts` 9.x
sudah memakai versi baru itu, sedangkan project ini masih `import 'package:flutter/material.dart'`.
Akibatnya `GoogleFonts.nunitoTextTheme(...)` tidak bisa dimasukkan ke `ThemeData`.

**Perbaikan** (`lib/core/theme/app_theme.dart`): TextTheme dibangun sendiri dengan
`GoogleFonts.nunito(textStyle: ...)`. Fungsi ini hanya mengembalikan `TextStyle`,
yang tipenya sama di semua package, jadi tidak bentrok.

## B. Daftar perbaikan lain

| File | Masalah | Perbaikan |
|---|---|---|
| `insights_screen.dart` | `maxY: maxCount + 1` bertipe `int`, padahal fl_chart meminta `double` (error compile) | `maxCount + 1.0` (2 tempat) |
| `test/widget_test.dart` | Masih tes counter bawaan, memanggil `MyApp` yang tidak ada (error) | Diganti tes logika: Validators, tanggal, InsightCalculator |
| `privacy_screen.dart` | `TextEditingController` di-dispose saat dialog masih animasi tutup (bisa error "used after dispose") | Dialog dipisah jadi `_DeleteAccountDialog` yang mengelola controllernya sendiri |
| `journal_list_screen.dart` | Parameter `[journal]` tanpa tipe | `[Journal? journal]` |
| `journal_list_screen.dart`, `reflection_history_screen.dart` | Lint `unnecessary_underscores` | `(_, __)` menjadi `(_, _)` |
| `AndroidManifest.xml` | Tidak ada izin `INTERNET` (google_fonts & Firebase gagal di build release) | Ditambahkan; label app jadi `myMindSpace` |

## C. Cara menjalankan setelah perbaikan

```powershell
cd C:\FLUTTER PROJECT\MyMindSpace
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

(Catatan: tombol akun demo sudah dihapus dari aplikasi. Gunakan Register untuk membuat akun.)

Catatan: info `package:flutter/material.dart is deprecated` boleh diabaikan untuk
sekarang. Itu hanya pemberitahuan, bukan error. Jangan migrasi import ke
`material_ui` dulu, karena `table_calendar` dan `fl_chart` masih memakai
`flutter/material.dart` dan bisa menimbulkan bentrok tipe baru.

## D. Persiapan Firebase (tanpa backend)

Tahap ini hanya MENYAMBUNGKAN project ke Firebase. Logika Auth/Firestore belum
diganti, jadi aplikasi tetap berjalan dengan data memori seperti sekarang.

1. **Pastikan front end sudah jalan** (bagian C) sebelum menyentuh Firebase.
2. Buka https://console.firebase.google.com, buat project `mymindspace`.
3. Di Console aktifkan nanti (boleh ditunda): Authentication (Email/Password) dan Cloud Firestore.
4. Pasang tool (sekali saja):
   ```powershell
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   ```
   Jika `flutterfire` tidak dikenali, tambahkan `%LOCALAPPDATA%\Pub\Cache\bin` ke PATH.
5. Di folder project:
   ```powershell
   flutter pub add firebase_core
   flutterfire configure
   ```
   Pilih project, lalu centang platform **android** dan **web** (kamu menjalankan di Chrome).
   Perintah ini membuat `lib/firebase_options.dart`.
6. Edit `lib/main.dart`:
   ```dart
   import 'package:firebase_core/firebase_core.dart';
   import 'firebase_options.dart';

   Future<void> main() async {
     WidgetsFlutterBinding.ensureInitialized();
     await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
     runApp(const MyMindSpaceApp());
   }
   ```
7. `flutter run -d chrome`. Jika app tampil normal, Firebase sudah tersambung ("Hello Firebase" selesai).

Jangan tambahkan `firebase_auth` / `cloud_firestore` dulu. Itu tahap backend:
isi `AuthRepository`, `MoodRepository`, dst. diganti tanpa mengubah nama method-nya,
sehingga ViewModel dan layar tidak perlu diubah.

Opsional: ID aplikasi Android sekarang `com.example.flutter_application_1`.
Untuk tugas kuliah boleh tetap dipakai. Jika ingin diganti, ganti SEBELUM `flutterfire configure`.

## E. Hal yang sudah dicek dan aman
- Alur navigasi, state loading/error/empty, validasi form, dan perhitungan insight sudah sesuai rancangan.
- Bahasa Insights deskriptif (tanpa sebab-akibat/diagnosis).
- Warna sesuai palet referensi (orange, indigo, lilac, peach, butter, sky, lime, maroon).

## F. Batasan yang perlu kamu tahu
Perbaikan ini dibuat tanpa Flutter SDK di lingkungan saya, jadi belum dikompilasi.
Perbaikan sudah dicocokkan dengan pesan error di screenshot dan hasil membaca seluruh kode.
Jalankan `flutter analyze`. Kalau masih ada error baru, kirim teks lengkapnya.
