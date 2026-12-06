# Laporan Revisi 4 myMindSpace

Status verifikasi: ditinjau secara statis. `dart format`, `flutter analyze`, `flutter test`, `flutter run`
BELUM dijalankan (tidak ada Flutter SDK di lingkungan pengerjaan).

## A. Header
- `PageHeading` (judul): ukuran font responsif 22-28 mengikuti lebar layar (sebelumnya tetap 30),
  line-height 1.2 untuk judul dua baris. `light` boleh kosong untuk judul satu baris.
- `PageHeader` (baru, widgets/page_header.dart): `[ <- ] Judul`, ikon dan judul sejajar tengah.
  Dipakai Check-in, Jurnal, Insight, Profil. Menggantikan `tab_back_header.dart` (hapus file lama).
- Seragam: padding atas 16, samping 20, jarak header ke konten `AppDimens.headerGap` (16).
  Beranda memakai padding halaman yang sama; karakter headernya (sapaan + avatar) dipertahankan.
- Warna, font, ikon, kartu, bottom navigation, dan struktur konten tidak diubah.

## B. Dashboard dan Check-in
Alur data sudah satu sumber (MoodViewModel, disimpan lokal per akun lewat SharedPreferences, bukan backend).
Yang disesuaikan dengan spesifikasi:
- Minggu = 7 hari terakhir (sebelumnya sejak hari Senin). Hari = hari ini. Bulan = bulan berjalan.
- `MoodViewModel.statsBetween` menghitung jumlah sesi check-in dan rata-rata
  (total intensitas / jumlah sesi) dari data aktual. Data tidak valid (intensitas di luar 1-5
  atau tanpa perasaan) diabaikan.
- Satu sesi check-in = satu hitungan, berapa pun jumlah perasaan yang dipilih.
- Belum ada data: jumlah 0 dan rata-rata "--" ("Belum ada data"). Satu angka di belakang koma.
- Dashboard otomatis diperbarui setelah check-in disimpan.

## Catatan jujur
- Data check-in tersimpan di perangkat/browser dan tidak hilang saat refresh, tetapi akun masih di memori:
  setelah refresh/tutup aplikasi kamu harus login lagi, lalu datanya muncul kembali (email yang sama).
- Pengujian otomatis ditambahkan (statistik, contoh 3 -> 5 -> 4, filter periode, data tidak valid).
  Pengujian tampilan perlu kamu lihat langsung di layar HP/Chrome (mode lebar sempit).
