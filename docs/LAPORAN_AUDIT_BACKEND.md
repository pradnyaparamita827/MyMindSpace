# Laporan audit & perbaikan: Flutter - REST API - Node.js - PostgreSQL

## Yang TIDAK bisa saya jalankan (harap diuji di komputer Anda)
Lingkungan tempat saya bekerja tidak punya PostgreSQL, Dart/Flutter, maupun akses internet. Jadi:

| Pengujian | Status |
|---|---|
| `npm test` (31 tes, database tiruan) | **Dijalankan, lulus** |
| Sintaks seluruh file backend (`node --check`) | **Dijalankan, lulus** |
| Pemeriksaan statis file Dart (kurung, import) | Dijalankan, bersih. Ini BUKAN pengganti `flutter analyze` |
| `flutter pub get`, `flutter analyze`, `flutter test` | **Belum dijalankan** (Flutter tidak tersedia di lingkungan saya) |
| Skenario 16 langkah ke PostgreSQL asli | **Belum dijalankan.** Skripnya sudah ditulis: `npm run test:integration` |
| Aplikasi di emulator/HP | **Belum dijalankan** |

SQL belum pernah dieksekusi pada PostgreSQL asli oleh saya. Karena itu skenario di bawah ini harus dijalankan
sebelum Anda menganggap integrasinya selesai:

```bash
cd backend
npm install
npm run db:migrate
npm run db:check
npm test
# PowerShell:
$env:ALLOW_INTEGRATION_TEST="yes"; npm run test:integration
cd ..
flutter pub get
flutter analyze
flutter test
```

## Temuan dan perbaikan (putaran ini)
| # | Temuan | Perbaikan |
|---|---|---|
| 1 | Token JWT disimpan di SharedPreferences (berkas teks biasa) | `flutter_secure_storage` lewat `TokenStore`; token lama dipindah otomatis lalu dihapus |
| 2 | Logout hanya membuang token di HP; token yang tersalin tetap berlaku 7 hari | `POST /api/auth/logout` + tabel `revoked_tokens` (per token, perangkat lain tidak terpengaruh) |
| 3 | Respons 401 pada data (mood, jurnal, ...) hanya muncul sebagai "gagal", pengguna tetap di layar utama | `ApiClient` membuang token dan memberi sinyal; `AuthViewModel` kembali ke login dengan pesan "Sesi berakhir"; `AuthGate` membersihkan data akun lama dari memori |
| 4 | `catch (_) {}` yang menelan kegagalan (seedDemo, clear, sinkronisasi aktivitas, pengingat, token) | Dihapus. Kegagalan dilempar ke pemanggil atau dicatat dengan `debugPrint`. `clear()` tidak lagi memanggil jaringan |
| 5 | ViewModel mengganti semua error dengan "Gagal menyimpan" sehingga server mati, validasi gagal, dan konflik tampak sama | `describeError`: pesan dari server/jaringan tampil (mis. "Tidak bisa terhubung ke server...") |
| 6 | `ActivityViewModel.load()` tanpa try/catch: server mati bisa membuat awal sesi macet | try/catch + properti `error` |
| 7 | Server mati saat aplikasi dibuka tampak seperti "belum login" tanpa alasan | Alasan tampil di layar login |
| 8 | Tidak ada pembatas percobaan login/register, header keamanan, CORS terbuka untuk semua | `security.js`: rate limit, header keamanan, CORS terbatas |
| 9 | `JWT_SECRET` contoh bawaan bisa dipakai; akun demo (password publik) aktif di production | Ditolak saat start; demo otomatis mati bila `NODE_ENV=production` |
| 10 | Endpoint pada daftar fitur belum ada: detail per ID, hapus pengingat, daftar aktivitas tersimpan, hapus satu aktivitas | Ditambahkan |
| 11 | Tidak ada pengujian ke PostgreSQL asli | `test/integration/pg.integration.js` |
| 12 | `.env` (password DB, JWT_SECRET) ikut di dalam ZIP yang Anda kirim | `.gitignore` diperbarui. **Ganti password PostgreSQL dan JWT_SECRET** bila ZIP itu pernah dibagikan |

## Pemeriksaan menyeluruh putaran kedua (seluruh isi proyek)
Dilakukan terhadap 98 file Dart, seluruh backend, konfigurasi Android/iOS, `pubspec.yaml`, dan dokumen.
Pemeriksaan otomatis: semua `import` menunjuk file yang ada, semua paket terdaftar di `pubspec`, 29 aset gambar ada, kurung seimbang di semua file.

| # | Temuan | Perbaikan |
|---|---|---|
| 13 | **Android memblokir HTTP biasa** (Android 9+): `http://10.0.2.2:3000` gagal dengan "Cleartext traffic not permitted" | `usesCleartextTraffic` hanya di manifest **debug/profile**. Build release tetap wajib HTTPS |
| 14 | `minSdk` mengikuti Flutter, padahal penyimpanan token terenkripsi butuh API 23 | `minSdk = maxOf(flutter.minSdkVersion, 23)` |
| 15 | iOS belum mengizinkan HTTP ke backend lokal | `NSAllowsLocalNetworking` di `Info.plist` (internet tetap wajib HTTPS) |
| 16 | Layar **Privasi dan data** masih menyatakan "data disimpan di perangkat (bukan di server)... penyimpanan online belum terhubung", sudah tidak benar | Teks diperbarui sesuai kenyataan |
| 17 | **Race condition**: jawaban 401 yang terlambat tiba dari akun lama bisa menghapus token akun yang baru login | Token dibuang hanya jika masih token yang dipakai request itu (+ tes) |
| 18 | `drop.sql` tidak memuat tabel `revoked_tokens` | Ditambahkan |

## Audit final (putaran ketiga)
Kode sumber pada ZIP `untuk_check_revisi` identik dengan versi final sebelumnya (perbaikan `session_helper.dart` sudah masuk).
`flutter pub get` dan `flutter analyze` pernah dijalankan pemilik proyek: 1 info, sudah diperbaiki. Backend: 31 tes lulus dan server terhubung ke PostgreSQL.

| # | Temuan | Perbaikan |
|---|---|---|
| 19 | ZIP kiriman membawa `backend/.env`, `.dart_tool` (berisi profil Chrome + Cookies), `.git`, `node_modules`, `local.properties` | Dikeluarkan dari arsip final. Riwayat Git diperiksa: tidak ada rahasia pernah tercatat. Instruksi ganti `DB_PASSWORD` dan `JWT_SECRET` di `docs/PANDUAN_RELEASE_DAN_KEAMANAN.md` |
| 20 | Build release bisa jatuh ke alamat `localhost` / `10.0.2.2` atau HTTP | `ApiConfig`: release **tanpa** alamat bawaan, wajib `API_BASE_URL` HTTPS non-lokal; jika tidak, pesan jelas dan tidak ada request (+ test) |
| 21 | APK release ditandatangani kunci debug tanpa pilihan lain | Signing dibaca dari `android/key.properties` (tidak dibuat, tidak ikut Git/ZIP); tanpa file itu tetap memakai kunci debug agar bisa dicoba |
| 22 | `allowBackup` aktif: pemulihan backup dapat merusak kunci enkripsi token dan menyalin data ke akun Google | `allowBackup=false` |
| 23 | Daily Check-in hanya diperiksa saat kembali dari latar belakang, tidak saat aplikasi terbuka melewati tengah malam | Timer pada `AuthGate` memeriksa ulang tepat setelah 00:00 waktu lokal |
| 24 | Teks Lupa Password masih menjanjikan "Kami akan mengirim tautan" walau fitur belum ada | Teks jujur: fitur belum tersedia. Tidak ada endpoint palsu |
| 25 | `Row` teks yang bisa overflow pada layar sempit / font besar (Login, Register, onboarding) | `Wrap` / `Expanded` |

Belum diubah dengan sengaja: `applicationId` (`com.example...`, pilihan nama ada padamu), reset password lewat email
(butuh layanan email sungguhan di server), dan desain UI (tidak ada alasan teknis).

## Pemeriksaan sesuai daftar di prompt
- **Auth**: register, login, logout (server + perangkat), `GET/PATCH/DELETE /api/auth/me`. Password bcrypt. User ID dari token.
- **Mood**: simpan/ubah (`PUT /moods/:id`), riwayat (`GET /moods`), detail, hapus. "Mood hari ini" = `GET /moods?from=&to=` dengan tanggal lokal HP,
  atau dihitung di aplikasi dari daftar (`MoodViewModel.todayDaily`); tidak dibuat endpoint terpisah karena tanggal "hari ini" ditentukan zona waktu pengguna.
- **Jurnal, Refleksi**: daftar, detail, simpan/ubah, hapus. **Pengingat**: ambil, simpan/ubah, hapus.
- **Aktivitas**: riwayat + tersimpan, simpan/ubah catatan, simpan/batal simpan, hapus satu catatan, hapus semua.
- **PostgreSQL**: semua tabel berelasi `user_id ... ON DELETE CASCADE`, primary key `(user_id, id)`, CHECK untuk nilai emosi/pemicu/jam,
  indeks per pengguna, `UNIQUE` satu Daily Check-in per hari. Semua query berparameter (`$1`, `$2`...), tidak ada penggabungan string dari input.
- **Isolasi data**: setiap query memakai `req.user.id` dari token. `user_id` di body diabaikan (ada tesnya).
  Data akun lain terlihat sebagai 404 pada detail dan `deleted: 0` pada hapus.

## Hal yang sengaja tidak diubah / batasan
- **Repository lokal lama** (`MoodRepository`, `JournalRepository`, dst.) masih ada, tetapi **tidak dipakai aplikasi** (`main.dart` memakai versi `Api*`).
  Hanya dipakai oleh test yang sudah ada. Satu-satunya data lokal yang disengaja: status onboarding, dan salinan pengaturan pengingat
  (agar notifikasi yang sudah terjadwal tidak terbatalkan bila server sedang mati saat aplikasi dibuka).
- **Tidak ada mode offline** untuk mood/jurnal/refleksi: bila server tidak terjangkau, aplikasi menampilkan pesan error, tidak berpura-pura tersimpan.
- **Data lama yang hanya ada di HP** (dari versi sebelum backend) tidak dipindahkan ke server.
- **Lupa password** belum didukung backend (layar tetap memberi tahu bahwa fitur belum tersedia).
- **Helmet / express-rate-limit** tidak bisa dipasang di lingkungan saya (tanpa internet), jadi fungsinya ditulis sendiri di `security.js`
  dan bisa diganti paket resminya kapan saja. Hitungan rate limit disimpan di memori satu proses.
- `flutter_secure_storage ^9.2.4` dipilih karena versi itu yang saya kenal; jika `pub get` menyarankan versi lebih baru, silakan naikkan.
