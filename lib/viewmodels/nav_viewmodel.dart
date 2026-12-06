import 'package:flutter/foundation.dart';

/// Menyimpan tab aktif Bottom Navigation agar halaman lain bisa berpindah tab.
class NavViewModel extends ChangeNotifier {
  int _index = 0;
  int get index => _index;

  void go(int i) {
    if (i == _index) return;
    _index = i;
    notifyListeners();
  }
}
