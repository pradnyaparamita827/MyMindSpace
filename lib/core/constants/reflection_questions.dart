class ReflectionQuestion {
  final String id;
  final String text;
  const ReflectionQuestion(this.id, this.text);
}

class ReflectionQuestions {
  static const all = <ReflectionQuestion>[
    ReflectionQuestion(
      'q_memorable',
      'Apa momen yang paling berkesan hari ini?',
    ),
    ReflectionQuestion(
      'q_comfort',
      'Apa yang membuatmu merasa nyaman hari ini?',
    ),
    ReflectionQuestion(
      'q_challenge',
      'Tantangan apa yang kamu hadapi hari ini?',
    ),
    ReflectionQuestion(
      'q_improve',
      'Apa yang ingin kamu lakukan lebih baik besok?',
    ),
    ReflectionQuestion('q_grateful', 'Apa yang kamu syukuri hari ini?'),
    ReflectionQuestion(
      'q_learned',
      'Apa yang kamu pelajari tentang dirimu hari ini?',
    ),
  ];

  /// Pertanyaan berganti setiap hari.
  static ReflectionQuestion forDate(DateTime date) {
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays;
    return all[dayOfYear % all.length];
  }
}
