# Pengujian manual (hal yang tidak bisa diuji otomatis)

Jalankan backend (`npm run dev`) lebih dulu. Gunakan emulator/HP Android untuk bagian notifikasi.

## A. Notifikasi pengingat (Android)
1. Login, buka **Profil -> Pengingat**. Aktifkan pengingat, izinkan notifikasi jika diminta (Android 13+).
2. Atur waktu 2 menit dari sekarang, simpan. Kunci layar. **Harapan:** notifikasi "Saatnya check-in" muncul tepat waktu
   (jika izin alarm presisi ditolak, bisa terlambat beberapa menit; itu normal).
3. Ubah waktu ke jam lain. **Harapan:** hanya satu jadwal aktif (yang lama tidak berbunyi).
4. Matikan pengingat. **Harapan:** notifikasi tidak muncul lagi.
5. Isi notifikasi hanya teks umum. Pastikan **tidak** memuat isi jurnal atau catatan.
6. Pengaturan tersimpan di server: `SELECT * FROM reminders;` di pgAdmin harus menampilkan jam/menit terbaru.
7. Aktifkan pengingat di akun A, **Keluar**, login akun B. **Harapan:** pengingat akun A tidak berbunyi untuk B.
8. Restart HP. **Harapan:** pengingat tetap berjalan.
9. Dengan HP mode offline, buka aplikasi. **Harapan:** jadwal notifikasi terakhir tidak dibatalkan.

## B. Check-in harian dan pergantian tanggal
1. Akun baru: selesai onboarding, daftar. **Harapan:** layar Mood Check-in muncul, lalu Beranda setelah disimpan.
2. Tutup lalu buka lagi aplikasi di hari yang sama. **Harapan:** langsung Beranda.
3. Menu Check-in: ubah suasana hati. **Harapan:** `SELECT id, date_key FROM mood_entries;` tetap **satu** baris `daily_YYYYMMDD` hari ini (diperbarui, bukan dobel).
4. Buat beberapa Quick Check-in. **Harapan:** tiap kali menjadi baris baru `quick_...`.
5. Pindahkan tanggal HP ke **besok** (Pengaturan -> Tanggal & waktu), lalu kembali ke aplikasi. **Harapan:** layar Check-in harian muncul lagi.
6. Biarkan aplikasi terbuka melewati pukul 00:00. **Harapan:** satu detik setelah tengah malam, Check-in harian muncul lagi.

## C. Akun dan sesi
1. Akun A isi data lalu **Keluar**. Daftar/login akun B. **Harapan:** tidak ada data A.
2. **Hapus akun** B. **Harapan:** `SELECT * FROM users;` tidak lagi memuat B dan seluruh datanya hilang.
3. Sesi berakhir: ubah `JWT_SECRET` lalu restart backend, buka aplikasi yang sedang login. **Harapan:** kembali ke Login dengan pesan "Sesi berakhir".
4. Matikan backend lalu simpan check-in. **Harapan:** pesan "Tidak bisa terhubung ke server", bukan "berhasil".
5. **Lupa password:** **Harapan:** halaman menyatakan fitur belum tersedia, tidak pernah menyatakan email terkirim.

## D. Tampilan
1. Pengaturan -> Tampilan -> **Ukuran font terbesar** dan **Ukuran tampilan terbesar**. Telusuri semua halaman: tidak ada teks terpotong atau tertimpa.
2. Emulator layar kecil (mis. 320 x 568 dp). Periksa Login, Register, Check-in, Beranda, Insights (grafik terbaca), Jurnal, Profil.
3. Rotasi layar (jika diizinkan) pada Check-in dan Jurnal.
4. Setiap halaman daftar punya keadaan kosong (akun baru), memuat (spinner), dan galat (matikan backend lalu buka Riwayat).

## E. Jika ada yang gagal
Salin pesan galat lengkap dari terminal atau tangkapan layar dan kirimkan.
