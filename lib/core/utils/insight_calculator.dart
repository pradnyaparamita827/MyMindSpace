import '../constants/emotions.dart';
import '../../models/mood_entry.dart';
import 'date_utils.dart';

class DailyAverage {
  const DailyAverage(this.day, this.average, this.count);
  final DateTime day;
  final double? average;
  final int count;
}

class InsightData {
  const InsightData({
    required this.total,
    required this.previousTotal,
    required this.average,
    required this.emotionCounts,
    required this.triggerCounts,
    required this.daily,
    required this.thisWeek,
    required this.lastWeek,
    required this.thisMonth,
    required this.lastMonth,
    this.heavyHighCount = 0,
  });

  final int total;
  final int previousTotal;
  final double? average;
  final Map<String, int> emotionCounts;
  final Map<String, int> triggerCounts;
  final List<DailyAverage> daily;
  final int thisWeek;
  final int lastWeek;
  final int thisMonth;
  final int lastMonth;

  /// Jumlah catatan berintensitas 5 dengan emosi yang terasa berat.
  final int heavyHighCount;

  int get change => total - previousTotal;
  String? get topEmotionId => _top(emotionCounts);
  String? get topTriggerId => _top(triggerCounts);

  static String? _top(Map<String, int> m) {
    String? best;
    var max = 0;
    m.forEach((k, v) {
      if (v > max) {
        max = v;
        best = k;
      }
    });
    return best;
  }
}

/// Menghitung insight sederhana dari data yang benar-benar dicatat pengguna.
/// Hasilnya hanya statistik deskriptif, bukan diagnosis atau sebab-akibat.
class InsightCalculator {
  static InsightData calculate(List<MoodEntry> all, int days, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final today = AppDateUtils.startOfDay(n);
    final endEx = DateTime(today.year, today.month, today.day + 1);
    final start = DateTime(today.year, today.month, today.day - (days - 1));
    final prevStart = DateTime(start.year, start.month, start.day - days);

    List<MoodEntry> between(DateTime a, DateTime b) => all
        .where((e) => !e.createdAt.isBefore(a) && e.createdAt.isBefore(b))
        .toList();

    final period = between(start, endEx);
    final previous = between(prevStart, start);

    final emotionCounts = <String, int>{};
    final triggerCounts = <String, int>{};
    var sum = 0;
    var heavyHigh = 0;
    for (final e in period) {
      sum += e.intensity;
      if (e.intensity >= 5 && e.emotions.any(Emotions.heavyIds.contains)) {
        heavyHigh++;
      }
      for (final id in e.emotions) {
        emotionCounts[id] = (emotionCounts[id] ?? 0) + 1;
      }
      for (final id in e.triggers) {
        triggerCounts[id] = (triggerCounts[id] ?? 0) + 1;
      }
    }

    final daily = <DailyAverage>[];
    for (var i = 0; i < days; i++) {
      final d = DateTime(start.year, start.month, start.day + i);
      final list = period
          .where((e) => AppDateUtils.isSameDay(e.createdAt, d))
          .toList();
      double? avg;
      if (list.isNotEmpty) {
        avg = list.fold<int>(0, (s, e) => s + e.intensity) / list.length;
      }
      daily.add(DailyAverage(d, avg, list.length));
    }

    final weekStart = AppDateUtils.startOfWeek(today);
    final lastWeekStart = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day - 7,
    );
    final monthStart = DateTime(today.year, today.month, 1);
    final lastMonthStart = DateTime(today.year, today.month - 1, 1);

    return InsightData(
      total: period.length,
      previousTotal: previous.length,
      average: period.isEmpty ? null : sum / period.length,
      emotionCounts: emotionCounts,
      triggerCounts: triggerCounts,
      daily: daily,
      thisWeek: between(weekStart, endEx).length,
      lastWeek: between(lastWeekStart, weekStart).length,
      thisMonth: between(monthStart, endEx).length,
      lastMonth: between(lastMonthStart, monthStart).length,
      heavyHighCount: heavyHigh,
    );
  }
}
