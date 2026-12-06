# Laporan Revisi 3 myMindSpace

Status verifikasi: ditinjau secara statis. `dart format`, `flutter analyze`, `flutter test`, `flutter run`
BELUM dijalankan (tidak ada Flutter SDK di lingkungan pengerjaan). Jalankan di komputermu.

## 1. Opening Screen
- `lib/views/splash/splash_screen.dart` (SplashScreen): logo tiga wajah emosi, "myMindSpace", tagline, latar gradien krem.
- Logo dibuat reusable: `lib/widgets/app_logo.dart` (dipakai juga di Login, tampilannya sama).
- Tampil sekali per peluncuran (AuthGate hanya dibuat sekali), minimal 2,2 detik dan menunggu status onboarding terbaca.
- Alur setelah Opening Screen (AuthGate): onboarding belum selesai -> onboarding; belum login -> Login;
  login tapi belum check-in hari ini -> check-in harian; sudah check-in -> Beranda.
- Status onboarding dan check-in harian tidak di-reset.
- Catatan jujur: login belum disimpan antar peluncuran (akun masih di memori), jadi setelah aplikasi ditutup
  alurnya berhenti di Login. Setelah autentikasi persisten (Firebase Auth) tersambung, gate yang sama
  otomatis melanjutkan ke check-in/Beranda.

## 2. Tombol Back sejajar judul
- AppBar bersama (AppScaffold): `centerTitle` dari true menjadi false dan `titleSpacing: 0`,
  sehingga semua halaman ber-AppBar (Self-Care dll.) tampil `[ <- ] Judul` dengan jarak konsisten.
  Untuk mengembalikan judul ke tengah: ubah `centerTitle: true` di `app_theme.dart`.
- Halaman tab (Insights, Jurnal, Check-in, Profil): `lib/widgets/tab_back_header.dart` (TabBackHeader),
  ikon dan judul satu baris, sejajar tengah vertikal. Profil sekarang punya judul "Profil".
- Fungsi Back tidak berubah. Halaman Beranda tidak diberi tombol Back.
- File lama `tab_back_button.dart` digantikan (boleh dihapus jika masih ada di proyekmu).

## 3. Tagline
- `lib/core/constants/app_strings.dart`: `Understand Your Feelings, One Day at a Time.`
- Dipakai di Opening Screen dan Login (tagline lama hanya ada di Login). Teks lain tidak diubah.

## Uji manual
Buka aplikasi: Opening Screen tampil lalu pindah sesuai status. Pindah-pindah tab: tidak muncul lagi.
Cek tombol Back di Insights, Jurnal, Check-in, Profil, Self-Care, Riwayat, Refleksi: sejajar judul.
