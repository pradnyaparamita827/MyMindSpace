import 'package:intl/intl.dart';

class AppDateUtils {
  /// Contoh: "2026-11-23" (field dateKey)
  static String dateKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  /// Contoh: "daily_20261123" (ID dokumen Daily Check-in, satu per hari)
  static String dailyEntryId(DateTime d) =>
      'daily_${DateFormat('yyyyMMdd').format(d)}';

  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Awal minggu (Senin)
  static DateTime startOfWeek(DateTime d) {
    final s = startOfDay(d);
    return DateTime(s.year, s.month, s.day - (s.weekday - 1));
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String greeting([DateTime? now]) {
    final h = (now ?? DateTime.now()).hour;
    if (h < 11) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  /// Format tanggal Indonesia. Memerlukan initializeDateFormatting('id_ID')
  /// di main(); jika belum, otomatis memakai format bawaan agar tidak error.
  static String _f(String pattern, DateTime d) {
    try {
      return DateFormat(pattern, 'id_ID').format(d);
    } catch (_) {
      return DateFormat(pattern).format(d);
    }
  }

  static String formatFull(DateTime d) => _f('EEEE, d MMMM yyyy', d);
  static String formatDayMonth(DateTime d) => _f('d MMM', d);
  static String formatWeekdayDay(DateTime d) => _f('EEE, d MMM', d);
  static String formatWeekdayShort(DateTime d) => _f('E', d);
  static String formatTime(DateTime d) => DateFormat('HH:mm').format(d);
  static String formatDateTime(DateTime d) => _f('d MMM yyyy, HH:mm', d);
  static String formatMonthYear(DateTime d) => _f('MMMM yyyy', d);

  static String relativeDay(DateTime d) {
    final today = startOfDay(DateTime.now());
    final target = startOfDay(d);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    return formatWeekdayDay(d);
  }
}
