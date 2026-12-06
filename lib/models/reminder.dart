class Reminder {
  final bool isEnabled;
  final int hour;
  final int minute;

  const Reminder({this.isEnabled = false, this.hour = 20, this.minute = 0});

  String get timeString =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  Reminder copyWith({bool? isEnabled, int? hour, int? minute}) => Reminder(
        isEnabled: isEnabled ?? this.isEnabled,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
      );
}
