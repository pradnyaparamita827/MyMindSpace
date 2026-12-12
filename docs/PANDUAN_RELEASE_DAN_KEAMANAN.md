# Panduan release dan keamanan myMindSpace

## 1. Sebelum proyek dibagikan (WAJIB)
File `backend/.env` berisi `DB_PASSWORD` dan `JWT_SECRET`. File itu **tidak ada** di arsip final, tetapi pernah
berada di ZIP yang dikirim sebelumnya, jadi anggap kedua nilai itu sudah diketahui orang lain dan **ganti sendiri**:

1. **Ganti password PostgreSQL.** Di pgAdmin: klik kanan server -> *Query Tool* pada database mana pun, lalu jalankan
   (ganti teksnya dengan password baru pilihanmu):
   ```sql
   ALTER USER postgres WITH PASSWORD 'password-baru-yang-kuat';
   ```
   Lalu ubah `DB_PASSWORD` di `backend/.env` dengan password yang sama.
2. **Buat JWT_SECRET baru** (teks acak 64 karakter):
   ```powershell
   node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
   ```
   Tempel hasilnya ke `JWT_SECRET` di `backend/.env`. Akibatnya semua token lama tidak berlaku lagi (semua pengguna harus login ulang).
3. Restart backend (`npm run dev`).
4. Jangan pernah menyertakan `backend/.env` pada ZIP, Git, atau tangkapan layar. `.gitignore` sudah mengecualikannya.
   Riwayat Git proyek ini sudah diperiksa: `.env`, file keystore, dan `local.properties` tidak pernah tercatat di dalamnya.

## 2. Konfigurasi debug vs release

| | Debug (`flutter run`) | Release (`flutter build apk --release`) |
|---|---|---|
| Alamat server | Bawaan: `http://10.0.2.2:3000/api` (emulator), `http://localhost:3000/api` (web/desktop) | **Tidak ada alamat bawaan.** Wajib `--dart-define=API_BASE_URL=https://...` |
| HTTP biasa | Diizinkan (manifest `src/debug` dan `src/profile` memuat `usesCleartextTraffic`) | **Ditolak** oleh Android dan oleh aplikasi (pesan "hanya boleh lewat HTTPS") |
| Alamat lokal (localhost, 10.0.2.2, 127.0.0.1) | Boleh | Ditolak oleh aplikasi |
| Tanda tangan APK | Kunci debug otomatis | `android/key.properties` (lihat bagian 4). Jika tidak ada, memakai kunci debug dan APK itu **tidak boleh dipublikasikan** |
| Akun demo di backend | Mati (aktif hanya bila `ENABLE_DEMO_ACCOUNT=true`) | Selalu mati bila `NODE_ENV=production` |

Contoh:
```powershell
# HP asli saat pengembangan (satu Wi-Fi dengan komputer)
flutter run --dart-define=API_BASE_URL=http://192.168.1.5:3000/api

# Build release
flutter build apk --release --dart-define=API_BASE_URL=https://api.domainmu.com/api
```

## 3. Backend untuk produksi (HTTPS)
Aplikasi release hanya mau bicara HTTPS, jadi backend harus berada di belakang HTTPS (Nginx/Caddy, atau layanan hosting
yang menyediakan sertifikat). Isi `.env` server:
```
NODE_ENV=production
TRUST_PROXY=1
CORS_ORIGINS=            # isi hanya jika dipakai sebagai web, mis. https://app.domainmu.com
ENABLE_DEMO_ACCOUNT=false
```
Setelah itu jalankan `npm run db:migrate` dan `npm start`.

## 4. applicationId dan tanda tangan (signing) Android
- **applicationId saat ini: `com.example.flutter_application_1`.** Ini nama bawaan template Flutter. Untuk tugas kuliah
  tidak masalah, tetapi Google Play menolak awalan `com.example`. Belum saya ubah karena nama paket adalah pilihanmu dan
  mengubahnya membuat Android menganggapnya aplikasi baru. Jika ingin mengubah: edit `applicationId` di
  `android/app/build.gradle.kts` (mis. `id.ac.kampusmu.mymindspace`). Bundle ID iOS diubah lewat Xcode.
- **Signing release** dibaca dari `android/key.properties`. Aku **tidak membuat keystore atau kredensial apa pun**; buat sendiri:
  ```powershell
  keytool -genkey -v -keystore $env:USERPROFILE\mymindspace-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
  ```
  Lalu buat `android/key.properties` (file ini sudah diabaikan Git):
  ```
  storePassword=<password keystore>
  keyPassword=<password key>
  keyAlias=upload
  storeFile=C:/Users/NAMAMU/mymindspace-upload.jks
  ```
  Simpan file `.jks` dan passwordnya di tempat aman. Jika hilang, aplikasi yang sudah dipublikasikan tidak bisa diperbarui.

## 5. Isi ZIP final
Tidak disertakan (dibuat ulang otomatis atau rahasia): `backend/.env`, `backend/node_modules`, `.dart_tool`, `build`, `.git`,
`.idea`, `*.iml`, `android/local.properties`, `.flutter-plugins-dependencies`, folder `ephemeral`, `Generated.xcconfig`,
`flutter_export_environment.sh`. Folder `.dart_tool` pada ZIP sebelumnya berisi profil Chrome hasil pengujian (termasuk Cookies).
Semua file sumber, aset, dan konfigurasi tetap ada. Setelah mengekstrak: `npm install` (backend) dan `flutter pub get` (Flutter).
Repository GitHub-mu tetap utuh di komputermu (`.git` tidak diubah).
