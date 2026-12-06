import 'package:flutter/foundation.dart';
import '../models/app_user.dart';
import '../repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repo) {
    restore();
  }
  final AuthRepository _repo;

  AppUser? _user;
  bool _loading = false;
  bool _restored = false;
  bool _justRegistered = false;
  String? _error;

  /// False selama sesi login tersimpan masih dibaca saat aplikasi dibuka.
  bool get restored => _restored;

  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get loading => _loading;
  String? get error => _error;

  /// Memulihkan sesi login yang tersimpan (dipanggil otomatis saat aplikasi dibuka).
  Future<void> restore() async {
    try {
      _user = await _repo.restoreSession();
    } catch (_) {
      _user = null;
    }
    _restored = true;
    notifyListeners();
  }

  /// True sekali setelah registrasi, agar sesi baru dimulai dengan data kosong.
  bool consumeJustRegistered() {
    final v = _justRegistered;
    _justRegistered = false;
    return v;
  }

  Future<bool> login(String email, String password) =>
      _run(() async => _user = await _repo.login(email, password));

  Future<bool> register(String name, String email, String password) =>
      _run(() async {
        _user = await _repo.register(name, email, password);
        _justRegistered = true;
      });

  Future<bool> updateName(String name) =>
      _run(() async => _user = await _repo.updateName(_user!.id, name));

  Future<bool> deleteAccount() => _run(() async {
        await _repo.deleteAccount(_user!.id);
        _user = null;
      });

  /// Mengembalikan pesan (String) jika gagal/belum tersedia, atau null jika berhasil.
  Future<String?> sendPasswordReset(String email) async {
    _loading = true;
    _error = null;
    notifyListeners();
    String? message;
    try {
      await _repo.sendPasswordReset(email);
    } on AuthException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Terjadi kendala. Silakan coba lagi.';
    }
    _loading = false;
    notifyListeners();
    return message;
  }

  Future<void> logout() async {
    await _repo.logout();
    _user = null;
    _error = null;
    notifyListeners();
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      _loading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Terjadi kendala. Silakan coba lagi.';
    }
    _loading = false;
    notifyListeners();
    return false;
  }
}
