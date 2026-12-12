import 'package:flutter/material.dart';

import '../../models/activity.dart';

/// Katalog aktivitas self-care. Semua teks bersifat umum dan aman, bukan saran
/// medis, dan tidak menjanjikan hasil tertentu.
class ActivityData {
  static const _peach = Color(0xFFFFE3D1);
  static const _butter = Color(0xFFFFF6C9);
  static const _sage = Color(0xFFE3F1E5);
  static const _sky = Color(0xFFDCEBFC);
  static const _pink = Color(0xFFFDE2EB);

  static const categories = <ActivityCategory>[
    ActivityCategory('rest', 'Istirahat', Icons.bedtime_outlined),
    ActivityCategory('body', 'Gerak ringan', Icons.directions_walk),
    ActivityCategory('calm', 'Menenangkan diri', Icons.spa_outlined),
    ActivityCategory('connect', 'Terhubung', Icons.chat_bubble_outline),
    ActivityCategory('express', 'Ekspresi dan kreatif', Icons.brush_outlined),
    ActivityCategory('organize', 'Merapikan pikiran', Icons.checklist_rounded),
  ];

  static ActivityCategory categoryById(String id) =>
      categories.firstWhere((c) => c.id == id, orElse: () => categories.first);

  static const all = <Activity>[
    Activity(
      id: 'share_story',
      title: 'Berbagi Cerita Baik',
      shortDesc: 'Ceritakan hal menyenangkan hari ini kepada orang terdekat.',
      minutes: 10,
      categoryId: 'connect',
      energy: ActivityEnergy.low,
      color: _peach,
      steps: [
        'Pilih satu orang yang nyaman kamu ajak bicara.',
        'Ceritakan satu hal baik yang kamu alami hari ini.',
        'Dengarkan juga ceritanya jika ia mau berbagi.',
        'Akhiri dengan mengucapkan terima kasih.',
      ],
      benefits: [
        'Membuat momen baik terasa lebih berkesan.',
        'Dapat mempererat kedekatan dengan orang sekitar.',
      ],
      reasonDefault: 'Berbagi cerita baik dapat membuat momen positif terasa lebih hangat.',
      reasons: {
        'happy': 'Berbagi cerita baik dapat membuat momen positif yang kamu rasakan terasa lebih berkesan.',
      },
    ),
    Activity(
      id: 'hobby',
      title: 'Melakukan Hobi Favorit',
      shortDesc: 'Luangkan waktu untuk hal yang kamu sukai.',
      minutes: 20,
      categoryId: 'express',
      energy: ActivityEnergy.medium,
      color: _sky,
      steps: [
        'Pilih satu hobi yang ingin kamu lakukan sekarang.',
        'Siapkan alat atau tempat yang kamu butuhkan.',
        'Lakukan tanpa target, nikmati prosesnya.',
        'Berhenti ketika sudah merasa cukup.',
      ],
      benefits: [
        'Memberi jeda yang menyenangkan dari rutinitas.',
        'Dapat membantu mengalihkan perhatian dengan cara yang sehat.',
      ],
      reasonDefault:
          'Melakukan hal yang kamu sukai dapat memberi jeda yang menyenangkan.',
      reasons: {
        'happy': 'Perasaan positifmu bisa dinikmati lebih lama lewat hal yang kamu sukai.',
        'sad': 'Melakukan hal yang kamu sukai dapat memberi jeda yang lembut dari perasaan sedih.',
      },
    ),
    Activity(
      id: 'photo',
      title: 'Abadikan Momen',
      shortDesc: 'Ambil satu foto dari hal kecil yang kamu syukuri.',
      minutes: 10,
      categoryId: 'express',
      energy: ActivityEnergy.low,
      color: _pink,
      steps: [
        'Lihat sekelilingmu dan cari sesuatu yang menyenangkan.',
        'Ambil satu atau dua foto tanpa terburu-buru.',
        'Perhatikan apa yang kamu rasakan saat melihatnya.',
        'Simpan sebagai kenangan kecil hari ini.',
      ],
      benefits: [
        'Melatih kita memperhatikan hal baik di sekitar.',
        'Menyimpan momen yang bisa dilihat kembali nanti.',
      ],
      reasonDefault:
          'Mengabadikan momen membantu kita memperhatikan hal baik di sekitar.',
      reasons: {
        'happy': 'Momen yang membuatmu senang layak diabadikan agar bisa dikenang lagi.',
      },
    ),
    Activity(
      id: 'gratitude',
      title: 'Tiga Hal yang Disyukuri',
      shortDesc: 'Tulis tiga hal kecil yang berjalan baik hari ini.',
      minutes: 5,
      categoryId: 'express',
      energy: ActivityEnergy.low,
      color: _butter,
      steps: [
        'Siapkan kertas, catatan di ponsel, atau jurnal.',
        'Tulis tiga hal kecil yang kamu syukuri hari ini.',
        'Baca kembali pelan-pelan dan rasakan perasaanmu.',
      ],
      benefits: [
        'Mengarahkan perhatian pada hal-hal baik.',
        'Mudah dilakukan kapan saja dalam waktu singkat.',
      ],
      reasonDefault: 'Menuliskan hal yang disyukuri dapat membantu melihat sisi baik hari ini.',
      reasons: {
        'happy': 'Menuliskan rasa syukur membantu perasaan positifmu terasa lebih nyata.',
      },
    ),
    Activity(
      id: 'friends',
      title: 'Waktu Bersama Orang Tersayang',
      shortDesc: 'Habiskan waktu santai dengan teman atau keluarga.',
      minutes: 30,
      categoryId: 'connect',
      energy: ActivityEnergy.high,
      color: _peach,
      steps: [
        'Pilih orang yang membuatmu nyaman.',
        'Ajak ngobrol, makan bersama, atau melakukan hal ringan bersama.',
        'Nikmati kebersamaannya tanpa tekanan.',
        'Pulang atau akhiri ketika sudah merasa cukup.',
      ],
      benefits: [
        'Dapat memperkuat rasa terhubung dengan orang lain.',
        'Membuat momen menyenangkan terasa lebih lengkap.',
      ],
      reasonDefault: 'Waktu bersama orang tersayang dapat membuat hari terasa lebih hangat.',
      reasons: {
        'happy': 'Merayakan perasaan senang bersama orang tersayang dapat membuatnya terasa lebih utuh.',
      },
    ),
    Activity(
      id: 'meditation',
      title: 'Meditasi Ringan',
      shortDesc: 'Duduk tenang dan perhatikan napasmu.',
      minutes: 5,
      categoryId: 'calm',
      energy: ActivityEnergy.low,
      color: _sage,
      steps: [
        'Duduk dengan nyaman dan pejamkan mata bila kamu mau.',
        'Perhatikan napas yang masuk dan keluar.',
        'Jika pikiran melayang, kembali lembut ke napasmu.',
        'Buka mata perlahan ketika sudah siap.',
      ],
      benefits: [
        'Memberi waktu hening untuk diri sendiri.',
        'Melatih perhatian pada saat ini.',
      ],
      reasonDefault: 'Meditasi ringan memberi ruang hening untuk menjaga keseimbangan diri.',
      reasons: {
        'calm': 'Suasana tenangmu bisa dijaga dengan beberapa menit hening dan sadar napas.',
      },
    ),
    Activity(
      id: 'read',
      title: 'Membaca Buku',
      shortDesc: 'Baca beberapa halaman buku yang kamu suka.',
      minutes: 15,
      categoryId: 'calm',
      energy: ActivityEnergy.low,
      color: _sky,
      steps: [
        'Pilih buku atau artikel yang ringan dan kamu sukai.',
        'Cari tempat duduk yang nyaman.',
        'Baca beberapa halaman tanpa target.',
        'Berhenti kapan pun kamu merasa cukup.',
      ],
      benefits: [
        'Mengalihkan perhatian ke hal yang menyenangkan.',
        'Membantu suasana tetap tenang.',
      ],
      reasonDefault: 'Membaca dapat membantu menjaga suasana tenang.',
      reasons: {
        'calm': 'Membaca cocok untuk menikmati suasana tenangmu dengan santai.',
      },
    ),
    Activity(
      id: 'nature',
      title: 'Menikmati Alam',
      shortDesc: 'Duduk atau berjalan di tempat yang hijau dan teduh.',
      minutes: 15,
      categoryId: 'body',
      energy: ActivityEnergy.medium,
      color: _sage,
      steps: [
        'Cari taman, halaman, atau tempat terbuka yang aman.',
        'Perhatikan pohon, langit, dan suara di sekitarmu.',
        'Tarik napas dalam-dalam beberapa kali.',
        'Kembali ketika sudah merasa cukup.',
      ],
      benefits: [
        'Memberi suasana berbeda dari ruangan tertutup.',
        'Dapat membuat pikiran terasa lebih lapang.',
      ],
      reasonDefault:
          'Berada di tempat terbuka dapat memberi suasana yang lebih lapang.',
      reasons: {
        'calm': 'Menikmati alam dapat melengkapi suasana tenang yang sedang kamu rasakan.',
      },
    ),
    Activity(
      id: 'stretch',
      title: 'Stretching Ringan',
      shortDesc: 'Regangkan leher, bahu, dan punggung dengan pelan.',
      minutes: 5,
      categoryId: 'body',
      energy: ActivityEnergy.low,
      color: _peach,
      steps: [
        'Berdiri atau duduk dengan punggung tegak.',
        'Angkat kedua tangan perlahan dan regangkan ke atas.',
        'Putar bahu dan miringkan leher dengan lembut.',
        'Berhenti jika ada rasa sakit dan lakukan sesuai kemampuanmu.',
      ],
      benefits: [
        'Dapat membantu tubuh terasa lebih rileks.',
        'Mudah dilakukan di mana saja.',
      ],
      reasonDefault:
          'Peregangan ringan dapat membantu tubuh terasa lebih rileks.',
      reasons: {
        'calm': 'Peregangan ringan membantu menjaga tubuh tetap nyaman saat suasana hatimu tenang.',
        'stressed': 'Peregangan ringan dapat membantu melepas ketegangan di tubuh saat banyak hal terasa menumpuk.',
        'angry': 'Peregangan ringan memberi jalan yang aman untuk melepas ketegangan di tubuh.',
      },
    ),
    Activity(
      id: 'music',
      title: 'Mendengarkan Musik',
      shortDesc: 'Putar lagu yang membuatmu nyaman.',
      minutes: 10,
      categoryId: 'calm',
      energy: ActivityEnergy.low,
      color: _pink,
      steps: [
        'Pilih lagu atau playlist yang terasa nyaman hari ini.',
        'Pakai headphone jika ada dan duduk dengan santai.',
        'Dengarkan sambil memperhatikan perasaanmu.',
        'Ganti atau hentikan kapan saja.',
      ],
      benefits: [
        'Dapat menemani dan menenangkan suasana.',
        'Mudah diakses dan bisa dilakukan sambil beristirahat.',
      ],
      reasonDefault:
          'Musik yang nyaman dapat menemani dan menenangkan suasana hati.',
      reasons: {
        'calm':
            'Musik yang menenangkan dapat membantu menjaga suasana tenangmu.',
        'sad': 'Musik yang nyaman dapat menemanimu melewati perasaan sedih tanpa memaksa diri.',
        'stressed':
            'Mendengarkan musik dapat memberi jeda singkat dari tekanan.',
      },
    ),
    Activity(
      id: 'new_hobby',
      title: 'Coba Hobi Baru',
      shortDesc: 'Coba satu hal baru yang ingin kamu ketahui.',
      minutes: 20,
      categoryId: 'express',
      energy: ActivityEnergy.medium,
      color: _butter,
      steps: [
        'Pikirkan satu hal yang selama ini ingin kamu coba.',
        'Cari panduan singkat atau video pengantarnya.',
        'Coba selama beberapa menit tanpa tuntutan hasil.',
        'Catat apa yang kamu rasakan setelahnya.',
      ],
      benefits: [
        'Memberi sedikit warna baru pada hari yang terasa biasa.',
        'Membuka kemungkinan minat baru.',
      ],
      reasonDefault:
          'Mencoba hal baru dapat memberi warna pada hari yang terasa biasa.',
      reasons: {
        'neutral': 'Saat hari terasa biasa saja, hal baru yang kecil dapat memberi sedikit warna.',
      },
    ),
    Activity(
      id: 'walk',
      title: 'Jalan Santai',
      shortDesc: 'Berjalan pelan di tempat yang aman dan nyaman.',
      minutes: 15,
      categoryId: 'body',
      energy: ActivityEnergy.medium,
      color: _sage,
      steps: [
        'Cari tempat yang aman dan nyaman.',
        'Mulailah berjalan secara perlahan.',
        'Perhatikan lingkungan di sekitarmu.',
        'Atur napas secara perlahan.',
        'Berhenti ketika sudah merasa cukup.',
      ],
      benefits: [
        'Memberi jeda dan mengalihkan perhatian sejenak.',
        'Membuat tubuh bergerak tanpa membebani.',
      ],
      reasonDefault: 'Jalan santai dapat memberi jeda dan membantu pikiran terasa lebih lapang.',
      reasons: {
        'neutral': 'Jalan santai dapat membantu hari yang terasa biasa menjadi sedikit lebih segar.',
        'sad': 'Berjalan pelan di tempat yang menyenangkan dapat memberi jeda dari perasaan sedih.',
        'anxious': 'Berjalan pelan membantu perhatianmu kembali ke sekitar dan ke langkahmu.',
        'angry': 'Jalan santai di tempat yang aman dapat memberi jeda dari situasi yang memicu emosi dan membantu mengalihkan perhatian sejenak.',
      },
    ),
    Activity(
      id: 'podcast',
      title: 'Dengarkan Podcast',
      shortDesc: 'Dengarkan topik ringan yang menarik buatmu.',
      minutes: 15,
      categoryId: 'calm',
      energy: ActivityEnergy.low,
      color: _sky,
      steps: [
        'Pilih topik yang ringan dan kamu minati.',
        'Duduk atau berbaring dengan nyaman.',
        'Dengarkan tanpa perlu mencatat apa pun.',
        'Hentikan kapan pun kamu mau.',
      ],
      benefits: [
        'Menambah wawasan dengan santai.',
        'Memberi teman bicara tanpa harus membalas.',
      ],
      reasonDefault:
          'Mendengarkan topik ringan dapat memberi suasana baru dengan santai.',
      reasons: {
        'neutral': 'Podcast ringan bisa menambah sedikit hal menarik di hari yang biasa saja.',
      },
    ),
    Activity(
      id: 'plan_day',
      title: 'Susun Rencana Harian',
      shortDesc: 'Tulis tiga hal yang ingin kamu lakukan hari ini.',
      minutes: 10,
      categoryId: 'organize',
      energy: ActivityEnergy.low,
      color: _butter,
      steps: [
        'Ambil kertas atau catatan di ponsel.',
        'Tulis tiga hal yang ingin kamu selesaikan hari ini.',
        'Urutkan dari yang paling mudah.',
        'Beri tanda ketika selesai, sekecil apa pun.',
      ],
      benefits: [
        'Membuat hari terasa lebih terarah.',
        'Memberi rasa selesai dari langkah-langkah kecil.',
      ],
      reasonDefault:
          'Rencana sederhana dapat membuat hari terasa lebih terarah.',
      reasons: {
        'neutral': 'Rencana harian yang sederhana dapat memberi arah pada hari yang terasa biasa.',
      },
    ),
    Activity(
      id: 'creative',
      title: 'Aktivitas Kreatif',
      shortDesc: 'Menggambar, mewarnai, atau membuat sesuatu yang kamu mau.',
      minutes: 15,
      categoryId: 'express',
      energy: ActivityEnergy.medium,
      color: _pink,
      steps: [
        'Siapkan kertas dan alat tulis atau warna.',
        'Gambar atau tulis apa pun tanpa memikirkan hasil.',
        'Biarkan tanganmu bergerak bebas.',
        'Simpan atau buang hasilnya, keduanya tidak apa-apa.',
      ],
      benefits: [
        'Memberi ruang mengekspresikan diri.',
        'Tidak ada hasil yang benar atau salah.',
      ],
      reasonDefault:
          'Aktivitas kreatif memberi ruang untuk mengekspresikan diri.',
      reasons: {
        'neutral': 'Kegiatan kreatif dapat membuat hari yang biasa saja terasa lebih berwarna.',
      },
    ),
    Activity(
      id: 'journal',
      title: 'Menulis Jurnal Perasaan',
      shortDesc: 'Tuangkan apa yang kamu rasakan ke dalam tulisan.',
      minutes: 10,
      categoryId: 'express',
      energy: ActivityEnergy.low,
      color: _peach,
      steps: [
        'Buka halaman Jurnal atau siapkan buku catatan.',
        'Tulis apa yang kamu rasakan dan apa yang terjadi.',
        'Tidak perlu rapi atau benar, tulis saja apa adanya.',
        'Baca kembali jika kamu mau, atau simpan untuk nanti.',
      ],
      benefits: [
        'Membantu memahami perasaan dengan lebih jelas.',
        'Memberi tempat aman untuk melepas isi pikiran.',
      ],
      reasonDefault: 'Menulis dapat membantu memahami dan melepas isi pikiran.',
      reasons: {
        'sad': 'Menulis perasaanmu dapat membantu memahaminya tanpa harus berpura-pura baik-baik saja.',
        'angry': 'Menulis apa yang membuatmu kesal dapat melepas emosi dengan cara yang aman.',
      },
    ),
    Activity(
      id: 'talk',
      title: 'Bicara dengan Orang Tepercaya',
      shortDesc: 'Ceritakan perasaanmu kepada teman atau keluarga.',
      minutes: 15,
      categoryId: 'connect',
      energy: ActivityEnergy.low,
      color: _sage,
      steps: [
        'Pilih orang yang kamu percaya dan merasa aman bersamanya.',
        'Katakan bahwa kamu ingin bercerita sebentar.',
        'Ceritakan apa yang kamu rasakan sebisamu.',
        'Kamu tidak harus mendapat solusi, didengarkan pun cukup.',
      ],
      benefits: [
        'Mengurangi rasa harus menanggung semuanya sendirian.',
        'Dapat memperkuat rasa terhubung.',
      ],
      reasonDefault: 'Berbagi dengan orang tepercaya dapat meringankan beban yang dirasakan sendiri.',
      reasons: {
        'sad': 'Bercerita kepada orang yang kamu percaya dapat membuatmu tidak merasa sendirian.',
      },
    ),
    Activity(
      id: 'breathing',
      title: 'Latihan Pernapasan',
      shortDesc: 'Tarik napas perlahan dan hembuskan lebih panjang.',
      minutes: 3,
      categoryId: 'calm',
      energy: ActivityEnergy.low,
      color: _sky,
      steps: [
        'Duduk dengan nyaman dan lemaskan bahu.',
        'Tarik napas lewat hidung selama empat hitungan.',
        'Hembuskan perlahan lewat mulut selama enam hitungan.',
        'Ulangi sekitar lima sampai sepuluh kali.',
        'Berhenti dan bernapas biasa jika terasa pusing.',
      ],
      benefits: [
        'Dapat membantu tubuh terasa lebih tenang.',
        'Bisa dilakukan di mana saja tanpa alat.',
      ],
      reasonDefault: 'Napas yang pelan dapat membantu tubuh dan pikiran terasa lebih tenang.',
      reasons: {
        'anxious': 'Latihan pernapasan dapat membantu menenangkan pikiran yang terasa penuh.',
        'angry': 'Napas yang pelan membantu memberi jarak sebelum kamu merespons situasi.',
      },
    ),
    Activity(
      id: 'grounding',
      title: 'Grounding 5-4-3-2-1',
      shortDesc: 'Kenali sekelilingmu dengan kelima inderamu.',
      minutes: 5,
      categoryId: 'calm',
      energy: ActivityEnergy.low,
      color: _butter,
      steps: [
        'Sebutkan 5 hal yang bisa kamu lihat.',
        'Sebutkan 4 hal yang bisa kamu sentuh.',
        'Sebutkan 3 hal yang bisa kamu dengar.',
        'Sebutkan 2 hal yang bisa kamu cium.',
        'Sebutkan 1 hal yang bisa kamu rasakan di mulut, lalu tarik napas pelan.',
      ],
      benefits: [
        'Membantu perhatian kembali ke saat ini.',
        'Sederhana dan bisa dilakukan kapan saja.',
      ],
      reasonDefault: 'Grounding membantu perhatian kembali ke hal-hal yang ada di sekitarmu.',
      reasons: {
        'anxious': 'Saat pikiran terasa penuh, grounding membantu perhatianmu kembali ke hal-hal nyata di sekitarmu.',
      },
    ),
    Activity(
      id: 'worries',
      title: 'Tulis Hal yang Dikhawatirkan',
      shortDesc: 'Pindahkan kekhawatiran dari kepala ke kertas.',
      minutes: 10,
      categoryId: 'organize',
      energy: ActivityEnergy.low,
      color: _pink,
      steps: [
        'Siapkan kertas atau catatan di ponsel.',
        'Tulis hal-hal yang sedang kamu khawatirkan.',
        'Tandai mana yang bisa kamu lakukan sesuatu, dan mana yang belum bisa.',
        'Pilih satu langkah kecil untuk hari ini, atau biarkan dulu.',
      ],
      benefits: [
        'Membuat pikiran yang berputar terasa lebih jelas.',
        'Membantu membedakan hal yang bisa dan belum bisa dikendalikan.',
      ],
      reasonDefault:
          'Menuliskan kekhawatiran dapat membuat pikiran terasa lebih jelas.',
      reasons: {
        'anxious': 'Memindahkan kekhawatiran ke kertas dapat meringankan pikiran yang berputar.',
      },
    ),
    Activity(
      id: 'small_steps',
      title: 'Pecah Jadi Langkah Kecil',
      shortDesc: 'Bagi satu tugas besar menjadi langkah yang mudah.',
      minutes: 10,
      categoryId: 'organize',
      energy: ActivityEnergy.low,
      color: _sage,
      steps: [
        'Pilih satu hal yang terasa membebani.',
        'Tulis langkah-langkah kecil untuk menyelesaikannya.',
        'Pilih satu langkah yang paling mudah.',
        'Lakukan langkah itu saja untuk sekarang.',
      ],
      benefits: [
        'Membuat tugas terasa lebih bisa dijalani.',
        'Memberi rasa maju lewat langkah kecil.',
      ],
      reasonDefault:
          'Langkah kecil membuat hal yang besar terasa lebih bisa dijalani.',
      reasons: {
        'anxious': 'Membagi pekerjaan menjadi langkah kecil dapat mengurangi rasa kewalahan.',
      },
    ),
    Activity(
      id: 'rest',
      title: 'Istirahat Sejenak',
      shortDesc: 'Berhenti sebentar dan biarkan dirimu beristirahat.',
      minutes: 10,
      categoryId: 'rest',
      energy: ActivityEnergy.low,
      color: _butter,
      steps: [
        'Hentikan sejenak apa yang sedang kamu kerjakan.',
        'Duduk atau berbaring dengan nyaman.',
        'Jauhkan layar dan biarkan pikiranmu santai.',
        'Kembali pelan-pelan ketika sudah siap.',
      ],
      benefits: [
        'Memberi waktu bagi tubuh dan pikiran untuk memulihkan tenaga.',
        'Mengurangi rasa terburu-buru.',
      ],
      reasonDefault: 'Beristirahat adalah bagian dari menjaga diri.',
      reasons: {
        'stressed': 'Berhenti sebentar memberi ruang untuk bernapas saat banyak hal terasa menumpuk.',
        'tired': 'Tubuh atau pikiranmu mungkin sedang membutuhkan istirahat, dan itu wajar.',
      },
    ),
    Activity(
      id: 'prioritize',
      title: 'Atur Prioritas',
      shortDesc: 'Pilih tiga hal terpenting dan tunda sisanya.',
      minutes: 10,
      categoryId: 'organize',
      energy: ActivityEnergy.low,
      color: _peach,
      steps: [
        'Tulis semua hal yang sedang ada di pikiranmu.',
        'Pilih tiga yang paling penting atau paling mendesak.',
        'Urutkan, lalu tandai yang boleh ditunda.',
        'Mulai dari yang pertama, satu per satu.',
      ],
      benefits: [
        'Mengurangi rasa harus melakukan semuanya sekaligus.',
        'Membuat fokus lebih jelas.',
      ],
      reasonDefault:
          'Mengatur prioritas membantu fokus pada hal yang paling penting.',
      reasons: {
        'stressed': 'Memilih prioritas membantu mengurangi rasa harus menyelesaikan semuanya sekaligus.',
      },
    ),
    Activity(
      id: 'outdoor',
      title: 'Aktivitas Ringan di Luar',
      shortDesc:
          'Berada di luar ruangan sebentar, misalnya di teras atau taman.',
      minutes: 15,
      categoryId: 'body',
      energy: ActivityEnergy.medium,
      color: _sage,
      steps: [
        'Keluar ke tempat terbuka yang aman, misalnya teras atau taman.',
        'Rasakan udara dan cahaya di sekitarmu.',
        'Bergeraklah dengan ringan, misalnya berjalan atau menyiram tanaman.',
        'Kembali ketika sudah merasa cukup.',
      ],
      benefits: [
        'Memberi suasana berbeda dari tempat kamu bekerja.',
        'Membantu tubuh bergerak tanpa membebani.',
      ],
      reasonDefault:
          'Berada di luar ruangan sebentar dapat memberi suasana yang berbeda.',
      reasons: {
        'stressed': 'Beraktivitas ringan di luar dapat memberi jarak dari hal yang menekan.',
      },
    ),
    Activity(
      id: 'pause',
      title: 'Ambil Jeda dari Pemicu',
      shortDesc: 'Menjauh sebentar dari situasi yang membuatmu kesal.',
      minutes: 10,
      categoryId: 'calm',
      energy: ActivityEnergy.low,
      color: _pink,
      steps: [
        'Katakan pada dirimu bahwa kamu butuh jeda sebentar.',
        'Pindah ke tempat yang aman dan lebih tenang.',
        'Tarik napas perlahan dan lemaskan bahu serta rahang.',
        'Tunda membalas atau mengambil keputusan sampai terasa lebih tenang.',
        'Jika terasa tidak aman, hubungi orang yang kamu percaya.',
      ],
      benefits: [
        'Memberi jarak sebelum merespons situasi.',
        'Membantu mengurangi keputusan yang diambil saat emosi memuncak.',
      ],
      reasonDefault:
          'Mengambil jeda membantu menenangkan diri sebelum merespons.',
      reasons: {
        'angry': 'Mengambil jeda dari situasi pemicu memberi waktu bagimu menenangkan diri sebelum merespons.',
      },
    ),
    Activity(
      id: 'nap',
      title: 'Tidur Singkat',
      shortDesc: 'Tidur 15 sampai 20 menit jika memungkinkan.',
      minutes: 20,
      categoryId: 'rest',
      energy: ActivityEnergy.low,
      color: _sky,
      steps: [
        'Cari tempat yang tenang dan nyaman.',
        'Atur alarm sekitar 20 menit agar tidak kebablasan.',
        'Pejamkan mata dan biarkan tubuhmu rileks.',
        'Bangun pelan-pelan dan minum air putih.',
      ],
      benefits: [
        'Dapat membantu tubuh terasa lebih segar.',
        'Singkat sehingga tidak mengganggu tidur malam.',
      ],
      reasonDefault: 'Tidur singkat dapat membantu tubuh memulihkan tenaga.',
      reasons: {
        'tired': 'Jika memungkinkan, tidur singkat dapat membantu tubuhmu memulihkan tenaga.',
      },
    ),
    Activity(
      id: 'water',
      title: 'Minum Air Putih',
      shortDesc: 'Minum segelas air dan istirahat sebentar.',
      minutes: 2,
      categoryId: 'rest',
      energy: ActivityEnergy.low,
      color: _sky,
      steps: [
        'Ambil segelas air putih.',
        'Minum perlahan sambil duduk.',
        'Rasakan tubuhmu selama beberapa saat.',
      ],
      benefits: [
        'Langkah kecil yang mudah untuk merawat tubuh.',
        'Dapat membantu tubuh terasa lebih segar.',
      ],
      reasonDefault:
          'Minum air putih adalah cara sederhana untuk merawat tubuhmu.',
      reasons: {
        'tired': 'Segelas air adalah cara sederhana dan ringan untuk merawat tubuh yang sedang lelah.',
      },
    ),
    Activity(
      id: 'relax',
      title: 'Relaksasi Ringan',
      shortDesc: 'Lemaskan tubuh dari kepala sampai kaki.',
      minutes: 10,
      categoryId: 'rest',
      energy: ActivityEnergy.low,
      color: _pink,
      steps: [
        'Duduk atau berbaring dengan nyaman.',
        'Lemaskan wajah, rahang, dan bahu.',
        'Lanjutkan melemaskan lengan, perut, dan kaki satu per satu.',
        'Bernapas pelan dan rasakan tubuhmu yang rileks.',
      ],
      benefits: [
        'Membantu tubuh melepas ketegangan.',
        'Mudah dilakukan tanpa alat.',
      ],
      reasonDefault: 'Relaksasi ringan membantu tubuh melepas ketegangan.',
      reasons: {
        'tired':
            'Relaksasi ringan memberi tubuhmu kesempatan melepas ketegangan.',
      },
    ),
    Activity(
      id: 'reduce_load',
      title: 'Kurangi yang Tidak Mendesak',
      shortDesc: 'Tunda hal yang belum perlu dikerjakan hari ini.',
      minutes: 10,
      categoryId: 'organize',
      energy: ActivityEnergy.low,
      color: _butter,
      steps: [
        'Lihat daftar hal yang ingin kamu lakukan hari ini.',
        'Tandai yang benar-benar mendesak.',
        'Tunda atau minta bantuan untuk sisanya.',
        'Beri izin pada dirimu untuk melakukan lebih sedikit hari ini.',
      ],
      benefits: [
        'Mengurangi beban saat tenagamu terbatas.',
        'Memberi ruang untuk beristirahat.',
      ],
      reasonDefault:
          'Mengurangi beban membantu menyisakan tenaga untuk hal yang penting.',
      reasons: {
        'tired': 'Saat tenagamu terbatas, menunda hal yang tidak mendesak memberi ruang untuk beristirahat.',
      },
    ),
  ];

  static Activity? byId(String id) {
    for (final a in all) {
      if (a.id == id) return a;
    }
    return null;
  }

  static List<Activity> inCategory(String categoryId) =>
      all.where((a) => a.categoryId == categoryId).toList();
}
