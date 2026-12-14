Application MyMindSpace
Dikerjakan Oleh :
Pradnyaparamita Annisa Handoko (NIM 24051214200)
Sistem Informasi 24F

## Deskripsi

myMindSpace merupakan aplikasi mobile yang dikembangkan untuk membantu pengguna mengenali dan memantau kondisi emosional melalui pencatatan suasana hati sehari-hari. Aplikasi ini dibuat sebagai tempat bagi pengguna untuk mencatat perasaan, memahami perubahan suasana hati, serta melakukan refleksi terhadap aktivitas yang telah dijalani.

Melalui fitur mood check-in, pengguna dapat mencatat suasana hati setiap hari sesuai dengan kondisi yang dirasakan. Data tersebut kemudian dapat dilihat kembali melalui riwayat mood sehingga pengguna dapat mengetahui perubahan suasana hati dari waktu ke waktu.

Selain itu, myMindSpace juga menyediakan fitur jurnal harian, refleksi diri, dan rekomendasi aktivitas yang dapat membantu pengguna membangun kebiasaan positif dalam menjaga kesejahteraan emosional.

Aplikasi ini dikembangkan menggunakan Flutter sebagai framework frontend, Node.js dan Express.js sebagai backend, serta PostgreSQL untuk menyimpan data pengguna dan aktivitas di dalam aplikasi.

## Fitur Aplikasi

Berikut beberapa fitur yang tersedia pada myMindSpace:

1. **Login dan Register**  
   Digunakan untuk membuat akun dan masuk ke aplikasi menggunakan akun masing-masing pengguna.

2. **Daily Mood Check-in**  
   Fitur untuk mencatat suasana hati pengguna setiap hari berdasarkan kondisi emosional yang sedang dirasakan.

3. **Mood History**  
   Menampilkan riwayat pencatatan suasana hati yang telah dilakukan pengguna.

4. **Mood Insights**  
   Menampilkan informasi mengenai pola dan perubahan suasana hati berdasarkan data check-in.

5. **Personal Journal**  
   Fitur untuk menuliskan perasaan, pikiran, maupun pengalaman yang dialami pengguna sehari-hari.

6. **Daily Reflection**  
   Membantu pengguna melakukan refleksi terhadap kegiatan dan pengalaman yang telah dijalani.

7. **Self-Care**  
   Menyediakan aktivitas yang berkaitan dengan perawatan diri dan kesejahteraan emosional.

8. **Activity Recommendation**  
   Memberikan rekomendasi aktivitas yang dapat dilakukan pengguna sesuai dengan kebutuhan dan kondisi emosionalnya.

9. **User Profile**  
   Digunakan untuk melihat dan mengelola informasi akun pengguna.

## Teknologi yang Digunakan

Pengembangan aplikasi myMindSpace menggunakan beberapa teknologi berikut:

- **Flutter** – Digunakan untuk membangun tampilan dan antarmuka aplikasi mobile.
- **Dart** – Bahasa pemrograman yang digunakan dalam pengembangan aplikasi Flutter.
- **Node.js** – Digunakan untuk menjalankan proses backend aplikasi.
- **Express.js** – Framework untuk membangun REST API.
- **PostgreSQL** – Digunakan sebagai database untuk menyimpan data pengguna dan aktivitas aplikasi.
- **JWT (JSON Web Token)** – Digunakan untuk proses autentikasi dan pengelolaan akses pengguna.

## Struktur Pengembangan

Pengembangan myMindSpace dibagi menjadi dua bagian utama:

- **Frontend:** Mengelola tampilan aplikasi, navigasi, interaksi pengguna, dan komunikasi dengan backend.
- **Backend:** Mengelola proses autentikasi, pengolahan data, serta komunikasi antara aplikasi dan database melalui REST API.

## Tujuan Pengembangan

Aplikasi myMindSpace dikembangkan untuk membantu meningkatkan kesadaran pengguna terhadap kondisi emosional diri sendiri melalui kebiasaan mencatat suasana hati dan melakukan refleksi secara rutin.

Dengan adanya aplikasi ini, pengguna diharapkan dapat lebih memahami perubahan emosional yang dialami serta memiliki ruang untuk mengenali dan mengevaluasi kondisi dirinya dalam kehidupan sehari-hari.

---

**Project:** myMindSpace  
**Platform:** Android  
**Frontend:** Flutter  
**Backend:** Node.js & Express.js  
**Database:** PostgreSQL

Perintah untuk jalankan pemeriksaan:

Backend :
cd backend
npm test

Flutter:
Flutter analyze
