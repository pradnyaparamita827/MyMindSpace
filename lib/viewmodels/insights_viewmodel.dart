import 'package:flutter/foundation.dart';

import '../core/utils/insight_calculator.dart';
import '../models/mood_entry.dart';

class InsightsViewModel extends ChangeNotifier {
  int _periodIndex = 0; // 0 = 7 hari, 1 = 30 hari
  int get periodIndex => _periodIndex;
  int get days => _periodIndex == 0 ? 7 : 30;

  void setPeriod(int index) {
    if (index == _periodIndex) return;
    _periodIndex = index;
    notifyListeners();
  }

  InsightData build(List<MoodEntry> entries) =>
      InsightCalculator.calculate(entries, days);
}
