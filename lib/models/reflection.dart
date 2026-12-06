class Reflection {
  final String id;
  final String questionId;
  final String question;
  final String answer;
  final String dateKey;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Reflection({
    required this.id,
    required this.questionId,
    required this.question,
    required this.answer,
    required this.dateKey,
    required this.createdAt,
    required this.updatedAt,
  });
}
