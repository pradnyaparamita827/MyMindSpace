import '../core/storage/user_json_store.dart';
import '../models/reminder.dart';

/// Repository pengaturan pengingat. Disimpan permanen di perangkat per akun.
class ReminderRepository {
  Reminder _reminder = const Reminder();
  final UserJsonStore _store = UserJsonStore('reminder');

  Future<void> switchUser(String? userKey) async {
    _store.setUser(userKey);
    _reminder = const Reminder();
    final data = await _store.read();
    if (data is Map) {
      try {
        final hour = data['hour'] as int;
        final minute = data['minute'] as int;
        if (hour >= 0 && hour < 24 && minute >= 0 && minute < 60) {
          _reminder = Reminder(
            isEnabled: data['isEnabled'] as bool,
            hour: hour,
            minute: minute,
          );
        }
      } catch (_) {
        _reminder = const Reminder();
      }
    }
  }

  Future<Reminder> get() async => _reminder;

  Future<void> save(Reminder r) async {
    _reminder = r;
    await _store.write({
      'isEnabled': r.isEnabled,
      'hour': r.hour,
      'minute': r.minute,
    });
  }

  Future<void> clear() async {
    _reminder = const Reminder();
    try {
      await save(_reminder);
    } catch (_) {}
  }
}
