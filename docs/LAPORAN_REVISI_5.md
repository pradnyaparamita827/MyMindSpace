# Laporan Revisi 5 myMindSpace

Status verifikasi: ditinjau secara statis. `dart format`, `flutter pub get`, `flutter analyze`,
`flutter test`, `flutter run` BELUM dijalankan (tidak ada Flutter SDK di lingkungan pengerjaan).
Notifikasi hanya bisa diuji di Android (perangkat/emulator), tidak di Chrome.

## Perintah wajib (sekali)
    flutter pub add crypto flutter_local_notifications timezone
    flutter pub get
Syarat plugin notifikasi: Flutter 3.32+ dan API bernama (versi 20 ke atas). Jika `flutter analyze`
menolak `initialize(settings: ...)`, `zonedSchedule(id: ...)`, atau `cancel(id: ...)`, kirim pesan errornya.

## Perubahan Android (jika kamu sudah mengubah file ini sendiri, GABUNGKAN, jangan timpa)
1. `android/app/build.gradle.kts`: `isCoreLibraryDesugaringEnabled = true` di compileOptions, dan blok
   `dependencies { coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4") }`.
2. `android/app/src/main/AndroidManifest.xml`: izin POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED,
   SCHEDULE_EXACT_ALARM, VIBRATE, dan dua <receiver> milik flutter_local_notifications.

## Tahap 1 Front end
- Dashboard: kartu Mood Hari Ini menampilkan perasaan terakhir + jam check-in (atau "Belum ada mood hari ini");
  Ringkasanmu punya tampilan kosong; kartu Akses Cepat seragam (tinggi minimum, ikon+teks sejajar, efek tekan);
  Refleksi menampilkan status/ringkasan jawaban hari ini.
- Check-in: pemilih intensitas 1-5 (lingkaran angka + keterangan tiap tingkat + deskripsi tingkat terpilih),
  validasi inline (perasaan dan pemicu), tombol Simpan dengan loading dan anti klik ganda.
- Header/judul/warna/font/spasi: sudah distandarkan di revisi 3-4 (PageHeader/PageHeading dioptimalkan, bukan dibuat baru).

## Tahap 2 Integrasi
- Dashboard, Check-in, Insight membaca MoodViewModel yang sama (satu sesi = satu hitungan).
- Jurnal: moodEntryId disimpan; detail jurnal menampilkan mood terkait (ketuk untuk detail check-in);
  edit jurnal mempertahankan relasi; menghapus jurnal TIDAK menghapus mood.

## Tahap 3 Penyimpanan permanen per akun (SharedPreferences)
- Jurnal, refleksi (dengan tanggal+waktu), pengaturan pengingat: kini persisten per akun
  (`UserJsonStore`, kunci `<namespace>_<email>`). Mood sudah persisten sejak revisi 2.
- Kegagalan simpan/hapus menghasilkan pesan jelas di layar.
- Keluar akun: data di memori dikosongkan dan notifikasi dibatalkan; login akun lain memuat data akun itu.
- Data contoh akun demo hanya diisi saat akun demo masih kosong (tidak menimpa data demo).

## Tahap 4 Autentikasi
- Akun dan sesi login disimpan lokal; password disimpan sebagai hash bergaram (SHA-256 berulang), bukan teks.
- Sesi dipulihkan saat aplikasi dibuka (langsung ke check-in harian/Beranda); logout menghapus sesi;
  email divalidasi; hapus akun menghapus akun + semua datanya; reset password tetap jujur (belum tersedia).
- PENTING: ini BUKAN keamanan server. Hash lokal hanya mencegah password terbaca langsung.
- Firebase: TIDAK dikonfigurasi (tidak ada kredensial). Langkah yang perlu kamu siapkan:
  1) project Firebase + `flutterfire configure` (android dan web) -> `lib/firebase_options.dart`;
  2) `flutter pub add firebase_core firebase_auth cloud_firestore`;
  3) isi `AuthRepository` dengan FirebaseAuth (nama method sama), lalu repository data dengan Firestore
     (path `users/{uid}/moods|journals|reflections|settings`) dan aturan keamanan per uid.

## Tahap 5 Notifikasi
- `LocalNotificationService` (Android): minta izin, jadwal harian berulang, jadwal lama dibatalkan saat jam diubah,
  dibatalkan saat dinonaktifkan atau keluar akun, dijadwalkan ulang saat login/aplikasi dibuka.
- Alarm presisi dicoba dulu; jika izin alarm presisi tidak ada, otomatis alarm tidak presisi (bisa terlambat).
- Jadwal memakai titik waktu UTC berulang harian: tepat untuk zona tanpa DST (mis. WIB); zona dengan DST bisa bergeser 1 jam.
- Di web/platform lain, layar menyatakan notifikasi belum berjalan (tidak ada status palsu).

## Tahap 6 Tambahan
- Riwayat Mood, Detail Mood, Self-Care (rekomendasi per perasaan terakhir): sudah tersedia dari revisi sebelumnya.
- Ekspor data: Profil > "Ekspor data saya" menyalin JSON (mood, jurnal, refleksi) AKUN AKTIF ke clipboard.
  Unduh file butuh paket tambahan (mis. share_plus) dan tidak dipasang.

## Tahap 7 Pengujian
Tes otomatis baru di `test/persistence_test.dart` (persistensi, isolasi akun, hash password, sesi, jadwal notifikasi
dengan notifikasi palsu, ekspor) dan `test/widget_test.dart`. Belum dijalankan.

## Perilaku yang berubah
Aplikasi kini mempertahankan login setelah ditutup, jadi tidak selalu kembali ke halaman Login.
Gunakan Profil > Keluar untuk logout.
