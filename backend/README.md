# myMindSpace Backend (Node.js + Express + PostgreSQL)

Tahap 1: **backend + database**. REST API (endpoint) dikerjakan di tahap 2.

## Struktur folder
```
mymindspace-backend/
├─ database/
│  ├─ schema.sql      <- membuat semua tabel (jalankan di pgAdmin)
│  └─ drop.sql        <- hapus semua tabel (hanya untuk development)
├─ scripts/
│  ├─ init-db.js      <- npm run db:init  (jalankan schema.sql dari terminal)
│  └─ check-db.js     <- npm run db:check (lihat daftar tabel)
├─ src/
│  ├─ config/db.js    <- koneksi PostgreSQL (Pool)
│  ├─ app.js          <- Express + route /api/health
│  └─ server.js       <- titik masuk: cek database lalu menyalakan server
├─ .env.example       <- contoh konfigurasi
└─ package.json
```

## Langkah 1 - Siapkan alat
1. Node.js (LTS) dari https://nodejs.org, cek: `node -v`
2. PostgreSQL + pgAdmin dari https://www.postgresql.org/download (pgAdmin ikut terpasang).
   Saat instalasi kamu membuat **password untuk user `postgres`**. Catat, nanti dipakai di `.env`.

## Langkah 2 - Buat database di pgAdmin
1. Buka pgAdmin, masukkan master password.
2. Di panel kiri: **Servers > PostgreSQL > Databases**. Klik kanan **Databases > Create > Database...**
3. Isi *Database*: `mymindspace`, lalu **Save**.

## Langkah 3 - Buat tabel
1. Klik kanan database `mymindspace` > **Query Tool**.
2. Buka `database/schema.sql` (ikon folder), atau copy-paste isinya.
3. Tekan **F5** (Execute). Muncul "Query returned successfully".
4. Klik kanan **Tables > Refresh**. Harus ada 7 tabel:
   `users, mood_entries, activity_logs, saved_activities, journals, reflections, reminders`.

## Langkah 4 - Jalankan backend
```bash
cd mymindspace-backend
npm install
cp .env.example .env        # Windows (CMD): copy .env.example .env
```
Buka `.env`, isi `DB_PASSWORD` dengan password PostgreSQL-mu. Lalu:
```bash
npm run db:check            # (opsional) menampilkan 7 tabel
npm run dev                 # menyalakan server (otomatis restart saat file berubah)
```
Berhasil jika terminal menampilkan:
```
Database terhubung: mymindspace
Server berjalan di http://localhost:3000
```
Buka http://localhost:3000/api/health di browser. Hasilnya `{"status":"ok", ...}`.

## Masalah umum
| Pesan | Penyebab / solusi |
|---|---|
| `password authentication failed` | `DB_PASSWORD` di `.env` salah |
| `database "mymindspace" does not exist` | Langkah 2 belum dilakukan / nama beda |
| `ECONNREFUSED 127.0.0.1:5432` | Service PostgreSQL belum jalan, atau port bukan 5432 |
| `EADDRINUSE :3000` | Port 3000 dipakai program lain, ubah `PORT` di `.env` |

## Pemetaan Flutter -> tabel
| Di aplikasi Flutter | Tabel PostgreSQL |
|---|---|
| AuthRepository / AppUser | `users` |
| MoodRepository / MoodEntry | `mood_entries` |
| ActivityRepository (logs) | `activity_logs` |
| ActivityRepository (saved) | `saved_activities` |
| JournalRepository / Journal | `journals` |
| ReflectionRepository / Reflection | `reflections` |
| ReminderRepository / Reminder | `reminders` |

Onboarding tetap lokal di perangkat. Daftar 29 aktivitas tetap di aplikasi (`activity_data.dart`),
jadi tabel hanya menyimpan `activity_id`.

---

# Tahap 2 - REST API: Autentikasi

## Yang perlu ditambahkan di `.env`
```
JWT_SECRET=<teks acak panjang>
JWT_EXPIRES_IN=7d
```
Buat nilai acak: `node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"`
Lalu `npm install` (ada paket baru: bcryptjs, jsonwebtoken).

## Endpoint
| Method | URL | Token? | Body | Hasil |
|---|---|---|---|---|
| POST | `/api/auth/register` | tidak | `name, email, password` | 201 `{ user, token }` |
| POST | `/api/auth/login` | tidak | `email, password` | 200 `{ user, token }` |
| GET | `/api/auth/me` | ya | - | 200 `{ user }` |
| PATCH | `/api/auth/me` | ya | `name` | 200 `{ user }` |
| DELETE | `/api/auth/me` | ya | - | 200 `{ message }` |

`user` = `{ id, name, email }` (sama dengan `AppUser` di Flutter).
Token dikirim di header: `Authorization: Bearer <token>`.

Kode status: 400 data tidak valid, 401 belum login / token salah, 409 email sudah terdaftar, 500 error server.
Semua error berbentuk `{ "message": "..." }`.

## Alur kerja satu request (contoh: login)
```
Flutter -> POST /api/auth/login
  app.js            : express.json() membaca body
  authRoutes.js     : URL cocok -> authController.login
  authController.js : validasi -> cari user di PostgreSQL -> bcrypt.compare -> buat JWT
  <- { user, token }
```
Route yang dilindungi (`/me`) melewati `middleware/auth.js` dulu: cek token -> cek user masih ada -> `req.user`.

## Mencoba
Pasang ekstensi **REST Client** di VS Code, buka `api-tests/auth.http`, klik **Send Request** di tiap blok.

---

# Tahap 4 - REST API data pengguna (mood, jurnal, refleksi, pengingat, aktivitas)

## Masalah yang diperbaiki
Sebelumnya hanya **akun** (`users`) yang masuk ke PostgreSQL. Mood, jurnal, dst. tidak pernah masuk
ke pgAdmin karena (1) backend belum punya endpoint untuknya, (2) aplikasi Flutter masih menyimpannya
di SharedPreferences, dan (3) `schema.sql` lama memakai `id UUID`, padahal Flutter membuat id berupa
teks (`daily_20261130`, `quick_...`), jadi database tidak akan menerimanya.

## Langkah wajib untuk database yang sudah dibuat
```bash
cd backend
npm install
npm run db:migrate     # mengubah id tabel data menjadi teks (tabel users TIDAK disentuh)
npm test               # 31 tes otomatis, tidak butuh PostgreSQL
npm run dev
```
`db:migrate` berhenti dengan pesan jika tabel yang akan diubah ternyata berisi data
(pakai `npm run db:migrate -- --force` hanya jika datanya memang boleh hilang).
Database baru cukup `npm run db:init` (atau jalankan `schema.sql` di pgAdmin).
Server menolak menyala bila schema masih versi lama, dengan pesan yang menyebut perintah di atas.

## Endpoint (semua butuh header `Authorization: Bearer <token>`)
| Method | URL | Fungsi |
|---|---|---|
| GET | `/api/moods?from=&to=` | daftar check-in (from/to opsional, format `2026-11-30`) |
| PUT | `/api/moods/:id` | simpan / perbarui check-in (id dari Flutter, mis. `daily_20261130`) |
| DELETE | `/api/moods/:id` · `/api/moods` | hapus satu / semua |
| GET · PUT · DELETE | `/api/journals` · `/api/journals/:id` | jurnal (pola sama dengan mood) |
| GET · PUT · DELETE | `/api/reflections` · `/api/reflections/:id` | refleksi harian |
| GET · PUT | `/api/reminder` | pengaturan pengingat (`isEnabled, hour, minute`) |
| GET | `/api/activities` | `{ logs, saved }` |
| PUT | `/api/activities/logs/:id` | simpan / perbarui catatan aktivitas |
| PUT · DELETE | `/api/activities/saved/:activityId` | simpan / batal simpan aktivitas |
| DELETE | `/api/activities` | hapus semua riwayat aktivitas |
| POST | `/api/demo/seed` | isi data contoh (khusus akun demo, aman diulang) |

- `PUT` bersifat **upsert**: id sama = diperbarui, jadi aman diulang dan tidak membuat data ganda.
  Respons 201 = baru dibuat, 200 = diperbarui.
- Setiap query memakai `user_id` dari token, bukan dari body, jadi satu akun tidak bisa membaca/menulis data akun lain.
- Waktu (`createdAt`, `updatedAt`, ...) wajib memakai zona waktu (mis. `2026-11-30T02:15:00Z`);
  waktu tanpa zona ditolak (400) agar tidak tersimpan bergeser.
- Kode status: 400 data tidak valid, 401 belum login, 403 bukan akun demo, 409 duplikat
  (mis. Daily Check-in ganda di hari yang sama), 503 database tidak terjangkau.

## Akun demo (hanya pengembangan, MATI secara bawaan)
Aplikasi tidak lagi memiliki tombol "Coba akun demo". Di server, akun demo hanya dibuat bila
`ENABLE_DEMO_ACCOUNT=true` di `.env` (dan tidak pernah di `NODE_ENV=production`). Biarkan `false`.
Jika akun `demo@mymindspace.com` sudah terlanjur ada di database, hapus lewat pgAdmin:
`DELETE FROM users WHERE email = 'demo@mymindspace.com';` (semua datanya ikut terhapus oleh CASCADE).

## Mencoba
Buka `api-tests/data.http` di VS Code (ekstensi REST Client). Hasil tersimpan bisa dicek di pgAdmin:
`SELECT * FROM mood_entries ORDER BY created_at DESC;`

## Catatan
- Tautan `mood_entry_id` / `activity_log_id` di `journals` dan `activity_logs` sengaja berupa teks biasa
  (bukan FOREIGN KEY); backend mengosongkannya sendiri saat check-in dihapus.
- Tes otomatis memakai database tiruan, jadi SQL-nya belum dijalankan oleh tes pada PostgreSQL asli.
  Pemeriksaan sungguhan: jalankan `api-tests/data.http`, lalu lihat tabelnya di pgAdmin.


---

# Tahap 5 - Audit keamanan, logout, dan uji PostgreSQL sungguhan

## Yang berubah
- **Logout sungguhan**: `POST /api/auth/logout` mencatat ID token (`jti`) ke tabel `revoked_tokens`;
  token itu langsung ditolak (401). Token di perangkat lain tidak ikut dibatalkan.
- **Token kedaluwarsa** dan **token palsu** kini diberi pesan berbeda (keduanya 401).
- **Pembatas request** (`src/middleware/security.js`): login maksimal 8 percobaan GAGAL per email+IP
  per 15 menit (login benar tidak dihitung), 40 gagal per IP; register 10 per IP per jam. Lewat batas = 429.
- **Header keamanan** setara pengaturan dasar Helmet, `Cache-Control: no-store`, `x-powered-by` dimatikan.
- **CORS dibatasi**: hanya localhost, atau daftar `CORS_ORIGINS` di `.env`. Aplikasi mobile tidak terpengaruh.
- `JWT_SECRET` contoh bawaan ditolak saat server menyala. Akun demo **mati secara bawaan** (lihat bagian Akun demo).
- Endpoint tambahan: `GET /api/moods/:id`, `/api/journals/:id`, `/api/reflections/:id` (404 bila bukan milik akun ini),
  `DELETE /api/reminder`, `GET /api/activities/saved`, `DELETE /api/activities/logs/:id`.
- Indeks `mood_entries(user_id, date_key)` untuk filter tanggal.

## Migrasi (aman, tidak menghapus data pengguna)
```bash
cd backend
npm run db:migrate     # menambah tabel revoked_tokens + indeks baru; tabel users tidak disentuh
npm run db:check       # daftar tabel, jumlah baris, status schema
```
Server menolak menyala bila `revoked_tokens` belum ada, dengan pesan yang menyebut perintah di atas.

## Pengujian
| Perintah | Isi |
|---|---|
| `npm test` | 31 tes dengan database TIRUAN (routing, token, validasi, rate limit, CORS, bentuk JSON, konsistensi `$n` SQL) |
| `npm run test:integration` | skenario 16 langkah ke **PostgreSQL sungguhan** (perlu `ALLOW_INTEGRATION_TEST=yes`) |

`test:integration` hanya membuat akun `it_...@mymindspace.test` dan menghapusnya di akhir.
PowerShell: `$env:ALLOW_INTEGRATION_TEST="yes"; npm run test:integration`

## Opsional: Helmet dan express-rate-limit
Fungsinya sudah tersedia di `security.js` tanpa dependensi tambahan. Jika ingin paket resminya:
`npm install helmet express-rate-limit`, lalu ganti `securityHeaders` / `rateLimit` di `app.js` dan `authRoutes.js`.
