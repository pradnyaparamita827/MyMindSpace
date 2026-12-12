import '../../models/activity.dart';
import '../../models/mood_entry.dart';
import '../constants/activity_data.dart';
import '../constants/emotions.dart';

/// Feedback emosional setelah check-in.
class MoodFeedback {
  final String headline; // "Kamu sedang merasa Marah dengan intensitas 4/5."
  final String message; // kalimat empatik sesuai perasaan
  final String intensityNote; // catatan sesuai tingkat intensitas
  final List<ActivityRecommendation>
  recommendations; // 2-4, yang pertama = utama

  const MoodFeedback({
    required this.headline,
    required this.message,
    required this.intensityNote,
    required this.recommendations,
  });

  ActivityRecommendation? get primary =>
      recommendations.isEmpty ? null : recommendations.first;
}

/// Rekomendasi aktivitas berbasis ATURAN (offline, tanpa API AI).
/// Bersifat umum dan aman; bukan diagnosis dan bukan pengganti bantuan profesional.
class ActivityRecommender {
  /// Daftar aktivitas per perasaan, urut dari yang paling diprioritaskan,
  /// untuk intensitas rendah (1-2), sedang (3), dan tinggi (4-5).
  static const Map<String, Map<String, List<String>>> _plans = {
    'happy': {
      'low': ['gratitude', 'photo', 'share_story', 'hobby', 'friends'],
      'mid': ['share_story', 'hobby', 'photo', 'gratitude', 'friends'],
      'high': ['gratitude', 'share_story', 'photo', 'hobby', 'friends'],
    },
    'calm': {
      'low': ['music', 'read', 'nature', 'stretch', 'meditation'],
      'mid': ['meditation', 'read', 'nature', 'stretch', 'music'],
      'high': ['meditation', 'music', 'stretch', 'nature', 'read'],
    },
    'neutral': {
      'low': ['podcast', 'creative', 'plan_day', 'walk', 'new_hobby'],
      'mid': ['new_hobby', 'walk', 'podcast', 'plan_day', 'creative'],
      'high': ['walk', 'plan_day', 'podcast', 'creative', 'new_hobby'],
    },
    'sad': {
      'low': ['music', 'hobby', 'walk', 'journal', 'talk'],
      'mid': ['journal', 'music', 'talk', 'walk', 'hobby'],
      'high': ['talk', 'journal', 'music', 'hobby', 'walk'],
    },
    'anxious': {
      'low': ['walk', 'small_steps', 'worries', 'breathing', 'grounding'],
      'mid': ['breathing', 'grounding', 'worries', 'small_steps', 'walk'],
      'high': ['breathing', 'grounding', 'worries', 'small_steps', 'walk'],
    },
    'stressed': {
      'low': ['music', 'stretch', 'outdoor', 'prioritize', 'rest'],
      'mid': ['prioritize', 'stretch', 'rest', 'music', 'outdoor'],
      'high': ['rest', 'stretch', 'music', 'prioritize', 'outdoor'],
    },
    'angry': {
      'low': ['journal', 'stretch', 'walk', 'breathing', 'pause'],
      'mid': ['walk', 'journal', 'stretch', 'breathing', 'pause'],
      'high': ['pause', 'breathing', 'stretch', 'journal', 'walk'],
    },
    'tired': {
      'low': ['water', 'relax', 'rest', 'nap', 'reduce_load'],
      'mid': ['rest', 'water', 'relax', 'nap', 'reduce_load'],
      'high': ['rest', 'nap', 'water', 'relax', 'reduce_load'],
    },
  };

  /// Kalimat feedback empatik per perasaan.
  static const Map<String, String> _messages = {
    'happy': 'Senang sekali kamu sedang merasakan hal positif hari ini! Yuk, nikmati dan abadikan momen baik ini.',
    'calm': 'Bagus! Kamu sedang berada dalam suasana yang tenang. Manfaatkan momen ini untuk menjaga keseimbangan dirimu.',
    'neutral': 'Tidak apa-apa jika hari ini terasa biasa saja. Kamu tidak harus selalu merasa bahagia atau sedih. Yuk, lakukan sesuatu yang menyenangkan untuk dirimu.',
    'sad': 'Tidak apa-apa untuk merasa sedih. Berikan dirimu waktu untuk memahami perasaan yang sedang kamu alami. Kamu tidak harus memaksakan diri untuk selalu terlihat baik-baik saja.',
    'anxious': 'Sepertinya ada sesuatu yang sedang membebani pikiranmu. Yuk, beri dirimu waktu sejenak untuk menenangkan diri dan fokus pada hal-hal yang ada di sekitarmu.',
    'stressed': 'Kamu mungkin sedang menghadapi banyak hal sekaligus. Tidak apa-apa untuk berhenti sebentar dan memberikan ruang bagi dirimu untuk beristirahat.',
    'angry': 'Sepertinya ada sesuatu yang membuatmu kesal. Perasaan marah adalah hal yang wajar. Berikan dirimu waktu untuk menenangkan diri sebelum merespons situasi.',
    'tired': 'Sepertinya tubuh atau pikiranmu sedang membutuhkan istirahat. Ingat, beristirahat juga merupakan bagian dari menjaga dirimu.',
  };

  /// Perasaan yang diutamakan untuk kalimat feedback jika ada beberapa.
  static const _feedbackPriority = [
    'angry',
    'anxious',
    'stressed',
    'sad',
    'tired',
    'neutral',
    'calm',
    'happy',
  ];

  static const _highNote =
      'Karena perasaan ini terasa cukup kuat, pelan-pelan saja ya. Pilih yang terasa paling ringan, '
      'dan berhenti kapan pun kamu mau. Jika terasa terlalu berat, pertimbangkan bercerita kepada '
      'orang yang kamu percaya atau tenaga profesional.';
  static const _midNote =
      'Ini saat yang baik untuk memahami dan mengelola perasaanmu dengan langkah kecil.';
  static const _lowNote =
      'Perasaan ini terasa ringan. Beberapa kegiatan kecil berikut bisa membantu menjaga suasana hatimu.';

  static String _level(int intensity) =>
      intensity >= 4 ? 'high' : (intensity == 3 ? 'mid' : 'low');

  /// Merekomendasikan 2-4 aktivitas untuk perasaan (boleh lebih dari satu) dan
  /// intensitas (1-5). [limit] mengganti jumlah maksimum bila perlu (mis. layar "semua").
  static List<ActivityRecommendation> recommend(
    List<String> emotionIds,
    int intensity, {
    int? limit,
  }) {
    final emotions = emotionIds.where(_plans.containsKey).toSet().toList();
    if (emotions.isEmpty) return const [];
    final level = _level(intensity.clamp(1, 5).toInt());

    // Beri skor: urutan lebih awal = skor lebih tinggi. Gabungkan antarperasaan.
    final score = <String, double>{};
    final topEmotion = <String, String>{};
    final topContribution = <String, double>{};
    for (final e in emotions) {
      final list = _plans[e]![level]!;
      for (var i = 0; i < list.length; i++) {
        final id = list[i];
        final contribution = (list.length - i).toDouble();
        score[id] = (score[id] ?? 0) + contribution;
        if (contribution > (topContribution[id] ?? 0)) {
          topContribution[id] = contribution;
          topEmotion[id] = e;
        }
      }
    }

    // Hindari saran yang bertentangan: saat tenaga terbatas atau perasaan kuat,
    // jangan sarankan kegiatan yang membutuhkan banyak tenaga.
    final lowEnergyOnly = intensity >= 4 || emotions.contains('tired');
    var ids = score.keys.where((id) {
      final a = ActivityData.byId(id);
      if (a == null) return false;
      if (lowEnergyOnly && a.energy == ActivityEnergy.high) return false;
      return true;
    }).toList();

    ids.sort((a, b) {
      final c = score[b]!.compareTo(score[a]!);
      return c != 0 ? c : a.compareTo(b);
    });

    final defaultMax = intensity >= 4
        ? 3
        : 4; // jangan membebani saat perasaan kuat
    final max = limit ?? defaultMax;
    if (ids.length > max) ids = ids.sublist(0, max);

    final strongNote = intensity >= 4
        ? ' Pilih yang terasa paling ringan untukmu dan berhenti kapan pun kamu mau.'
        : '';

    return [
      for (final id in ids)
        ActivityRecommendation(
          ActivityData.byId(id)!,
          '${ActivityData.byId(id)!.reasons[topEmotion[id]] ?? ActivityData.byId(id)!.reasonDefault}$strongNote',
        ),
    ];
  }

  /// Rekomendasi untuk satu catatan check-in.
  static List<ActivityRecommendation> forEntry(MoodEntry entry, {int? limit}) =>
      recommend(entry.emotions, entry.intensity, limit: limit);

  static MoodFeedback feedbackFor(MoodEntry entry) {
    final labels = entry.emotions.map((id) => Emotions.byId(id).label).toList();
    final joined = labels.length <= 1
        ? labels.join()
        : '${labels.sublist(0, labels.length - 1).join(', ')} dan ${labels.last}';
    final primaryEmotion = _feedbackPriority.firstWhere(
      entry.emotions.contains,
      orElse: () => entry.emotions.isEmpty ? 'neutral' : entry.emotions.first,
    );
    final intensity = entry.intensity.clamp(1, 5).toInt();
    return MoodFeedback(
      headline: 'Kamu sedang merasa $joined dengan intensitas $intensity/5.',
      message: _messages[primaryEmotion] ?? _messages['neutral']!,
      intensityNote: intensity >= 4
          ? _highNote
          : (intensity == 3 ? _midNote : _lowNote),
      recommendations: forEntry(entry),
    );
  }

  /// Hanya untuk pengujian/validasi data.
  static Map<String, Map<String, List<String>>> get plans => _plans;
}
