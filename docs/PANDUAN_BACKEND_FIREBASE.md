# Panduan Peralihan ke Backend (Firebase)

Front end myMindSpace sudah lengkap. Semua data kini disimpan lokal di perangkat per akun (SharedPreferences).
Tahap backend menggantikan lapisan Repository saja; layar dan ViewModel tidak perlu diubah.

## Yang perlu kamu siapkan (saya tidak membuat atau mengarang kredensial)
1. Project Firebase di https://console.firebase.google.com.
2. Aktifkan Authentication (Email/Password) dan Cloud Firestore.
3. Di folder proyek: `dart pub global activate flutterfire_cli`, lalu `flutterfire configure`
   (pilih android dan web). Ini membuat `lib/firebase_options.dart`.
4. `flutter pub add firebase_core firebase_auth cloud_firestore`.
5. Di `main.dart`, setelah `WidgetsFlutterBinding.ensureInitialized()`:
   `await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);`

## Repository yang diganti (nama method dipertahankan)
| Repository sekarang | Diganti dengan | Lokasi data (Firestore) |
|---|---|---|
| AuthRepository (akun + hash lokal) | FirebaseAuth | Auth + `users/{uid}` (name, email, createdAt) |
| MoodRepository | Firestore | `users/{uid}/moods/{id}` |
| JournalRepository | Firestore | `users/{uid}/journals/{id}` |
| ReflectionRepository | Firestore | `users/{uid}/reflections/{id}` |
| ReminderRepository | Firestore | `users/{uid}/settings/reminder` |
| ActivityRepository | Firestore | `users/{uid}/activityLogs/{id}` dan `users/{uid}/settings/activities` (saved) |
`switchUser(email)` menjadi `uid` dari FirebaseAuth. Notifikasi tetap lokal (LocalNotificationService).

Format dokumen sama dengan JSON yang sudah dipakai di `_toJson/_fromJson` tiap repository
(mood: id, type, emotions, intensity, triggers, note, dateKey, createdAt, updatedAt).
Gunakan `Timestamp` atau tetap ISO-8601 string secara konsisten.

## Aturan keamanan Firestore (contoh awal)
    rules_version = '2';
    service cloud.firestore {
      match /databases/{database}/documents {
        match /users/{uid}/{document=**} {
          allow read, write: if request.auth != null && request.auth.uid == uid;
        }
      }
    }

## Urutan kerja yang disarankan
1. Auth dulu (login, daftar, sesi, lupa password nyata lewat `sendPasswordResetEmail`, hapus akun).
2. Mood -> Jurnal -> Refleksi -> Pengingat -> Aktivitas, satu per satu, jalankan `flutter test` tiap tahap.
3. Opsional: migrasi data lokal lama ke Firestore saat pertama login.
Setelah backend dipasang, `UserJsonStore` bisa dihapus atau dipakai sebagai cache offline.
