# Laporan Revisi 2 myMindSpace

Status verifikasi: kode ditulis dan ditinjau secara statis (import, tipe, alur). `dart format`,
`flutter analyze`, `flutter test`, dan `flutter run` BELUM dijalankan (tidak ada Flutter SDK di
lingkungan pengerjaan). Jalankan sendiri, lalu kirim hasilnya jika ada error.

## Bagian yang direvisi
1. Onboarding: konten (ilustrasi, judul, deskripsi) kini di tengah area antara "Lewati" dan indikator.
   Teks, ilustrasi, warna, urutan halaman tidak diubah.
2. Tombol kembali (panah kiri, kiri atas) di Insights, Jurnal, Check-in, Profil: widget
   `TabBackButton`. Karena keempatnya tab Bottom Navigation, tombol membawa ke tab Beranda
   (sama dengan tombol kembali sistem Android), sehingga navigasi tidak rusak.
3. Warna ikon emosi Check-in: kartu kini berwarna berani (kuning, biru, teal, indigo, hijau,
   oranye, merah, pink). Bentuk wajah dan ekspresi tidak berubah. Warna di halaman lain tidak berubah
   (warna baru memakai field tambahan boldColor/boldFace/onBold).
4. Onboarding Mood Check-in harian (AuthGate + CheckinScreen(onboarding: true)).
5. Mengubah suasana hati: tab Check-in menampilkan Daily Check-in hari ini untuk diubah.

## Logika Daily Check-in
- Daily Check-in punya ID per tanggal LOKAL (`daily_YYYYMMDD`), jadi hanya ada satu per hari.
- Setelah login/daftar, `SessionHelper.startSession` memuat data akun dari penyimpanan lokal
  lalu memeriksa `todayDaily`. Belum ada: onboarding Mood Check-in tampil. Sudah ada: langsung Beranda.
- Setelah menyimpan di onboarding: `DailyCheckinViewModel.markDone()` lalu AuthGate menampilkan Beranda.
- Saat aplikasi dibuka kembali dari latar belakang (mis. berganti hari), AuthGate memeriksa ulang.
- Data mood per akun disimpan di SharedPreferences (kunci `mood_entries_<email>`), bukan Firebase.
- Menyimpan perubahan daily memperbarui catatan yang sama (tanpa duplikat). Check-in cepat tetap terpisah.
- Home, Riwayat, dan Insight membaca MoodViewModel yang sama, jadi otomatis ikut berubah.

## Catatan jujur
- Akun masih di memori (belum ada Firebase Auth), jadi setelah aplikasi ditutup kamu harus login lagi.
  Setelah login dengan email yang sama di hari yang sama, data dan status check-in dimuat kembali.
- Onboarding Mood Check-in tidak punya tombol "Lewati" (sesuai permintaan).
- Jurnal dan refleksi masih di memori (tidak diminta untuk dipersistenkan).

## Daftar uji manual (11 skenario)
1 Login akun baru: onboarding Check-in muncul. 2 Simpan: masuk Beranda. 3 Tutup, buka, login lagi
(hari sama): langsung Beranda. 4 Menu Check-in: terisi data hari ini. 5 Ubah lalu simpan: pesan
"Perubahan check-in berhasil disimpan", tanpa duplikat. 6 Riwayat: terlihat. 7 Insight: terbaru.
8 Ganti tanggal perangkat ke besok lalu buka ulang: onboarding muncul lagi. 9 Tombol kembali
di 4 halaman. 10 Onboarding awal: konten di tengah. 11 Warna kartu emosi.
