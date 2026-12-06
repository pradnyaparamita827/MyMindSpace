# Laporan Perbaikan Front End myMindSpace (versi final)

Status verifikasi: kode ditulis dan ditinjau secara statis. `dart format`, `flutter analyze`,
`flutter test`, `flutter run` perlu dijalankan di komputermu (Flutter SDK tidak ada di
lingkungan pengerjaan):

    flutter pub add shared_preferences
    flutter pub get
    dart format .
    flutter analyze
    flutter test
    flutter run -d chrome

## Ditambahkan di putaran terakhir
- Pemilih tanggal dan jam berbahasa Indonesia (lib/widgets/id_pickers.dart), dipakai di filter
  tanggal Jurnal dan pengaturan Pengingat. Tidak butuh paket lokalisasi tambahan.
- docs/PANDUAN_NOTIFIKASI_PENGINGAT.md untuk tahap notifikasi.

## Belum dikerjakan (sengaja)
- Notifikasi pengingat nyata: lihat docs/PANDUAN_NOTIFIKASI_PENGINGAT.md.
- Reset password lewat email dan penyimpanan data online: butuh Firebase Auth/Firestore (tahap backend).
