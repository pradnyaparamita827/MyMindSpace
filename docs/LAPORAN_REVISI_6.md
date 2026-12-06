# Laporan Revisi 6: Mood Feedback dan Rekomendasi Aktivitas

Status verifikasi: ditinjau secara statis. `flutter pub get`, `flutter analyze`, `flutter test`, `flutter run`
BELUM dijalankan (tidak ada Flutter SDK di lingkungan pengerjaan). Ilustrasi sudah dibuat dan dilihat
langsung (29 gambar PNG), tetapi tampilan di aplikasi perlu kamu lihat sendiri.

## Langkah wajib
1. Daftarkan aset di `pubspec.yaml`, di bawah `flutter:` setelah `uses-material-design: true`:

       assets:
         - assets/activities/

   (jangan menimpa pubspec.yaml-mu; cukup tambahkan tiga baris ini dengan indentasi 2 spasi).
2. Salin folder `assets/activities` (29 gambar) ke proyek.
3. `flutter pub get`, lalu `flutter analyze` dan `flutter test`.
Jika aset belum terdaftar, kartu menampilkan ikon pengganti (tidak crash).

## Alur
Check-in -> Simpan -> halaman Feedback (sapaan, mood + intensitas, kalimat empatik, satu aktivitas utama,
"Lihat rekomendasi lainnya", "Ke Dashboard") -> Dashboard "Rekomendasi untukmu" (grid 2 kolom, 2-4 kartu)
-> Detail Aktivitas -> Mulai Aktivitas -> Tandai Selesai -> (opsional) perasaan setelah aktivitas -> (opsional) jurnal.

## Aturan rekomendasi (offline, tanpa AI)
- `lib/core/utils/activity_recommender.dart`: daftar prioritas per perasaan x intensitas (rendah 1-2, sedang 3, tinggi 4-5),
  digabung antarperasaan tanpa duplikat. Intensitas 4-5: maksimal 3 aktivitas, tanpa aktivitas bertenaga tinggi, dan
  pesan "pilih yang paling ringan, berhenti kapan pun". Perasaan "lelah" juga menyaring aktivitas bertenaga tinggi.
- Feedback memakai teks dari spesifikasimu; untuk beberapa perasaan, kalimat yang paling relevan dipilih
  (marah > cemas > tertekan > sedih > lelah > biasa saja > tenang > senang).
- Intensitas 4-5 menambahkan saran bercerita kepada orang tepercaya atau tenaga profesional.

## File baru
models/activity.dart, core/constants/activity_data.dart (29 aktivitas), core/utils/activity_recommender.dart,
repositories/activity_repository.dart, viewmodels/activity_viewmodel.dart, widgets/activity_card.dart (ActivityCard, ActivityGrid,
ActivityIllustration), widgets/activity_recommendation_section.dart, widgets/mood_feedback_widget.dart,
views/activity/activity_detail_screen.dart, views/mood/mood_feedback_screen.dart, assets/activities/*.png, test/activity_test.dart.

## File diubah
Check-in (menampilkan feedback setelah simpan), Dashboard (bagian rekomendasi), Self-Care (kini browser aktivitas:
rekomendasi, tersimpan, kategori), Insight (bagian "Aktivitas self-care"), Jurnal (model + editor + daftar: tautan aktivitas),
routes, main, SessionHelper, MoodViewModel (lastSaved).

## Data dan penyimpanan
Riwayat aktivitas (status, tanggal/waktu, id check-in terkait, perasaan setelah aktivitas) dan aktivitas tersimpan
disimpan permanen per akun (SharedPreferences), tidak tercampur antar-akun, dihapus saat hapus akun.
Perasaan setelah aktivitas hanya diisi pengguna; aplikasi tidak pernah menyimpulkan mood membaik.

## Yang perlu kamu ketahui
- Status "Belum dicoba / Sedang dilakukan / Selesai" berlaku per check-in (konteks). Dari "Semua aktivitas" tanpa
  check-in, status dihitung terpisah.
- Self-Care lama (daftar teks) digantikan browser kartu berilustrasi; fitur lamanya (rekomendasi menurut perasaan terakhir,
  kategori, disclaimer, kembali ke Beranda) tetap ada. `core/constants/self_care_data.dart` kini tidak dipakai (boleh dihapus).
- Ilustrasi digambar sendiri (gaya kawaii datar); bukan karya ilustrator profesional.
