import 'dart:async';

/// Pemberitahuan bahwa sesi login tidak berlaku lagi (token kedaluwarsa,
/// sudah di-logout, atau akun dihapus). Dikirim oleh lapisan jaringan saat
/// server menjawab 401; AuthViewModel mendengarkannya dan mengembalikan
/// pengguna ke layar login.
class SessionEvents {
  SessionEvents._();

  static final StreamController<void> _controller =
      StreamController<void>.broadcast();

  static Stream<void> get expired => _controller.stream;

  static void notifyExpired() => _controller.add(null);
}
