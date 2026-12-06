# Panduan Mengaktifkan Notifikasi Pengingat (tahap berikutnya)

Status sekarang: pengaturan pengingat (aktif/nonaktif dan jam) tersimpan di aplikasi, tetapi
notifikasi BELUM dijadwalkan di perangkat. Layar Pengingat dan Profil sudah menyatakan hal ini
dengan jujur lewat `ReminderViewModel.notificationsAvailable`.

Kenapa belum dikerjakan: penjadwalan notifikasi memakai plugin `flutter_local_notifications`.
Plugin ini berubah besar di versi 20 (parameter jadi named), 21 (butuh compileSdk 36, AGP 8.11,
Flutter 3.38+), dan versi terbaru (23.x). Plugin juga menuntut perubahan Gradle (core library
desugaring) dan AndroidManifest. Salah sedikit saja, build Android yang sudah jalan bisa rusak,
dan penjadwalan hanya bisa diuji di perangkat/emulator Android asli (tidak bisa di Chrome).
Karena itu langkah ini sebaiknya dikerjakan bersama hasil `flutter analyze` dari komputermu.

## Titik sambung yang sudah siap
- `lib/services/notification_service.dart`: interface `NotificationService`
  (`isAvailable`, `scheduleDaily(Reminder)`, `cancel()`) dan `NoopNotificationService`.
- `lib/viewmodels/reminder_viewmodel.dart`: memanggil service saat pengingat diubah.
- `lib/main.dart`: `const NoopNotificationService()` tinggal diganti implementasi nyata.
- Layar Pengingat dan Profil otomatis berubah status setelah `isAvailable == true`.

## Langkah ringkas
1. `flutter pub add flutter_local_notifications timezone flutter_timezone`
2. Ikuti bagian "Android setup" di README plugin untuk versi yang terpasang
   (desugaring, compileSdk, izin POST_NOTIFICATIONS, receiver).
3. Buat `LocalNotificationService implements NotificationService`:
   inisialisasi plugin, minta izin notifikasi, `scheduleDaily` memakai `zonedSchedule`
   dengan `matchDateTimeComponents: DateTimeComponents.time`, `cancel` memakai `cancel`.
4. Isi notifikasi hanya "Saatnya check-in" (jangan pernah menampilkan isi catatan/jurnal).
5. Ganti `NoopNotificationService()` di `main.dart` dan uji di Android.
