import 'dart:async';
import 'dart:convert';

import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/session_events.dart';
import 'package:flutter_application_1/core/storage/token_store.dart';
import 'package:flutter_application_1/models/mood_entry.dart';
import 'package:flutter_application_1/repositories/api_auth_repository.dart';
import 'package:flutter_application_1/repositories/api_mood_repository.dart';
import 'package:flutter_application_1/repositories/auth_repository.dart';
import 'package:flutter_application_1/viewmodels/auth_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Menguji lapisan Flutter -> REST API dengan server PALSU (MockClient).
/// Yang diuji: URL, method, header Authorization, bentuk JSON, pembacaan respons,
/// dan penanganan error. Pengujian ke backend + PostgreSQL asli ada di
/// backend/test/integration/pg.integration.js.
http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

MoodEntry _entry() => MoodEntry(
  id: 'daily_20261130',
  entryType: 'daily',
  emotions: const ['calm', 'happy'],
  intensity: 4,
  triggers: const ['work'],
  note: null,
  dateKey: '2026-11-30',
  createdAt: DateTime.utc(2026, 11, 30, 2, 15),
  updatedAt: DateTime.utc(2026, 11, 30, 2, 15),
);

void main() {
  late InMemoryTokenStore tokens;

  setUp(() async {
    tokens = InMemoryTokenStore();
    TokenStore.instance = tokens;
    await tokens.write('token-A');
  });

  group('ApiClient', () {
    test('mengirim Bearer token dan mengembalikan JSON', () async {
      late http.Request seen;
      final api = ApiClient(
        client: MockClient((req) async {
          seen = req;
          return _json({'ok': true});
        }),
      );
      final data = await api.send('GET', '/moods');
      expect(data['ok'], true);
      expect(seen.method, 'GET');
      expect(seen.url.path.endsWith('/moods'), true);
      expect(seen.headers['Authorization'], 'Bearer token-A');
    });

    test(
      'tanpa token -> ApiException 401 dan tidak ada request ke server',
      () async {
        await tokens.clear();
        var called = false;
        final api = ApiClient(
          client: MockClient((req) async {
            called = true;
            return _json({});
          }),
        );
        await expectLater(
          api.send('GET', '/moods'),
          throwsA(isA<ApiException>().having((e) => e.status, 'status', 401)),
        );
        expect(called, false);
      },
    );

    test(
      '401 dari server: token dibuang dan SessionEvents.expired dikirim',
      () async {
        var events = 0;
        final sub = SessionEvents.expired.listen((_) => events++);
        final api = ApiClient(
          client: MockClient(
            (req) async => _json({'message': 'Sesi berakhir.'}, 401),
          ),
        );
        await expectLater(
          api.send('GET', '/moods'),
          throwsA(isA<ApiException>()),
        );
        await Future<void>.delayed(Duration.zero);
        expect(await tokens.read(), isNull);
        expect(events, 1);
        await sub.cancel();
      },
    );

    test(
      '401 terlambat dari akun lama tidak mengeluarkan akun yang baru login',
      () async {
        var events = 0;
        final sub = SessionEvents.expired.listen((_) => events++);
        final gate = Completer<void>();
        final api = ApiClient(
          client: MockClient((req) async {
            await gate.future; // jawaban baru tiba setelah akun berganti
            return _json({'message': 'Sesi berakhir.'}, 401);
          }),
        );
        final pending = api.send('GET', '/moods'); // memakai token-A
        await Future<void>.delayed(Duration.zero);
        await tokens.write('token-B'); // akun B login
        gate.complete();
        await expectLater(pending, throwsA(isA<ApiException>()));
        await Future<void>.delayed(Duration.zero);
        expect(await tokens.read(), 'token-B');
        expect(events, 0);
        await sub.cancel();
      },
    );

    test(
      'pesan error dari server dipakai apa adanya (tidak disembunyikan)',
      () async {
        final api = ApiClient(
          client: MockClient(
            (req) async => _json({
              'message': 'Daily Check-in untuk hari ini sudah ada.',
            }, 409),
          ),
        );
        await expectLater(
          api.send('PUT', '/moods/x', body: {}),
          throwsA(
            isA<ApiException>()
                .having((e) => e.status, 'status', 409)
                .having((e) => e.message, 'message', contains('sudah ada')),
          ),
        );
        expect(
          await tokens.read(),
          'token-A',
          reason: '409 tidak boleh membuang token',
        );
      },
    );

    test(
      'server tidak terjangkau -> ApiException status 0 dengan pesan jelas',
      () async {
        final api = ApiClient(
          client: MockClient(
            (req) async => throw http.ClientException('refused'),
          ),
        );
        await expectLater(
          api.send('GET', '/moods'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.status, 'status', 0)
                .having(
                  (e) => e.message,
                  'message',
                  contains('Tidak bisa terhubung'),
                ),
          ),
        );
      },
    );

    test(
      'respons 500 bukan JSON tetap menghasilkan pesan yang bisa dibaca',
      () async {
        final api = ApiClient(
          client: MockClient(
            (req) async => http.Response('<html>oops</html>', 500),
          ),
        );
        await expectLater(
          api.send('GET', '/moods'),
          throwsA(
            isA<ApiException>().having(
              (e) => e.message,
              'message',
              contains('500'),
            ),
          ),
        );
      },
    );

    test(
      'describeError memakai pesan ApiException, selain itu pesan cadangan',
      () {
        expect(
          describeError(const ApiException(0, 'Server mati'), 'x'),
          'Server mati',
        );
        expect(describeError(StateError('?'), 'cadangan'), 'cadangan');
      },
    );
  });

  group('ApiMoodRepository', () {
    ApiMoodRepository repoWith(MockClient mock) =>
        ApiMoodRepository(client: ApiClient(client: mock));

    test('save: PUT /moods/:id dengan JSON dan waktu UTC yang benar', () async {
      late http.Request seen;
      final repo = repoWith(
        MockClient((req) async {
          seen = req;
          return _json({'entry': {}}, 201);
        }),
      );
      await repo.switchUser('A@x.com');
      await repo.save(_entry());

      expect(seen.method, 'PUT');
      expect(seen.url.path.endsWith('/moods/daily_20261130'), true);
      final body = jsonDecode(seen.body) as Map<String, dynamic>;
      expect(body['type'], 'daily');
      expect(body['emotions'], ['calm', 'happy']);
      expect(body['intensity'], 4);
      expect(body['triggers'], ['work']);
      expect(body['note'], isNull);
      expect(body['dateKey'], '2026-11-30');
      expect(body['createdAt'], '2026-11-30T02:15:00.000Z');
      expect(
        body.containsKey('user_id'),
        false,
        reason: 'user ditentukan dari token, bukan body',
      );
    });

    test('save gagal -> melempar error (tidak pura-pura sukses)', () async {
      final repo = repoWith(
        MockClient(
          (req) async =>
              _json({'message': 'Data yang dikirim tidak valid.'}, 400),
        ),
      );
      await repo.switchUser('a@x.com');
      await expectLater(repo.save(_entry()), throwsA(isA<ApiException>()));
    });

    test('save tanpa sesi -> error, bukan diam-diam hilang', () async {
      final repo = repoWith(MockClient((req) async => _json({})));
      await expectLater(repo.save(_entry()), throwsA(isA<ApiException>()));
    });

    test(
      'getAll membaca "entries", mengubah waktu ke lokal, urut terbaru dulu',
      () async {
        final repo = repoWith(
          MockClient(
            (req) async => _json({
              'entries': [
                {
                  'id': 'daily_20261129',
                  'type': 'daily',
                  'emotions': ['sad'],
                  'intensity': 2,
                  'triggers': <String>[],
                  'note': null,
                  'dateKey': '2026-11-29',
                  'createdAt': '2026-11-29T02:00:00.000Z',
                  'updatedAt': '2026-11-29T02:00:00.000Z',
                },
                {
                  'id': 'daily_20261130',
                  'type': 'daily',
                  'emotions': ['calm', 'happy'],
                  'intensity': 4,
                  'triggers': ['work'],
                  'note': 'ok',
                  'dateKey': '2026-11-30',
                  'createdAt': '2026-11-30T02:15:00.000Z',
                  'updatedAt': '2026-11-30T02:15:00.000Z',
                },
              ],
            }),
          ),
        );
        await repo.switchUser('a@x.com');
        final list = await repo.getAll();
        expect(list.map((e) => e.id), ['daily_20261130', 'daily_20261129']);
        expect(list.first.createdAt.isUtc, false);
        expect(list.first.createdAt.toUtc(), DateTime.utc(2026, 11, 30, 2, 15));
        expect(list.first.note, 'ok');
      },
    );

    test(
      'getAll tanpa sesi mengembalikan kosong (data akun lain tidak bocor)',
      () async {
        final repo = repoWith(
          MockClient((req) async => _json({'entries': []})),
        );
        await repo.switchUser('a@x.com');
        await repo.switchUser(null);
        expect(await repo.getAll(), isEmpty);
      },
    );

    test(
      'getAll gagal -> melempar error agar ViewModel menampilkannya',
      () async {
        final repo = repoWith(
          MockClient((req) async => throw http.ClientException('x')),
        );
        await repo.switchUser('a@x.com');
        await expectLater(repo.getAll(), throwsA(isA<ApiException>()));
      },
    );

    test('delete memanggil DELETE /moods/:id', () async {
      late http.Request seen;
      final repo = repoWith(
        MockClient((req) async {
          seen = req;
          return _json({'deleted': 1});
        }),
      );
      await repo.switchUser('a@x.com');
      await repo.delete('quick_1');
      expect(seen.method, 'DELETE');
      expect(seen.url.path.endsWith('/moods/quick_1'), true);
    });
  });

  group('ApiAuthRepository', () {
    final user = {'id': 'u1', 'name': 'Rina', 'email': 'r@x.com'};

    test('login menyimpan token ke TokenStore', () async {
      await tokens.clear();
      final repo = ApiAuthRepository(
        client: MockClient(
          (req) async => _json({'user': user, 'token': 'token-baru'}),
        ),
      );
      final u = await repo.login('R@X.com ', 'abc12345');
      expect(u.id, 'u1');
      expect(await tokens.read(), 'token-baru');
    });

    test(
      'login salah: pesan server tampil dan token tidak tersimpan',
      () async {
        await tokens.clear();
        final repo = ApiAuthRepository(
          client: MockClient(
            (req) async =>
                _json({'message': 'Email atau password salah.'}, 401),
          ),
        );
        await expectLater(
          repo.login('r@x.com', 'salah'),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              'Email atau password salah.',
            ),
          ),
        );
        expect(await tokens.read(), isNull);
      },
    );

    test('berganti akun: token akun lama diganti token akun baru', () async {
      final repo = ApiAuthRepository(
        client: MockClient(
          (req) async => _json({'user': user, 'token': 'token-B'}),
        ),
      );
      await repo.login('b@x.com', 'abc12345');
      expect(await tokens.read(), 'token-B');
    });

    test(
      'logout: token dibatalkan di server lalu dibuang di perangkat',
      () async {
        final seen = <http.Request>[];
        final repo = ApiAuthRepository(
          client: MockClient((req) async {
            seen.add(req);
            return _json({'message': 'Berhasil keluar.'});
          }),
        );
        await repo.logout();
        expect(seen.single.method, 'POST');
        expect(seen.single.url.path.endsWith('/auth/logout'), true);
        expect(seen.single.headers['Authorization'], 'Bearer token-A');
        expect(await tokens.read(), isNull);
      },
    );

    test(
      'logout saat server mati: tetap keluar di perangkat dan tidak melempar',
      () async {
        final repo = ApiAuthRepository(
          client: MockClient((req) async => throw http.ClientException('x')),
        );
        await repo.logout();
        expect(await tokens.read(), isNull);
      },
    );

    test(
      'restoreSession: token ditolak (401) -> dibuang, hasil null',
      () async {
        final repo = ApiAuthRepository(
          client: MockClient(
            (req) async => _json({'message': 'Sesi berakhir.'}, 401),
          ),
        );
        expect(await repo.restoreSession(), isNull);
        expect(await tokens.read(), isNull);
      },
    );

    test(
      'restoreSession: server mati -> error jelas, token DIPERTAHANKAN',
      () async {
        final repo = ApiAuthRepository(
          client: MockClient((req) async => throw http.ClientException('x')),
        );
        await expectLater(repo.restoreSession(), throwsA(isA<AuthException>()));
        expect(await tokens.read(), 'token-A');
      },
    );
  });

  group('AuthViewModel', () {
    test(
      'sesi berakhir (401 di mana pun) mengembalikan pengguna ke login',
      () async {
        await tokens.clear();
        final repo = ApiAuthRepository(
          client: MockClient((req) async {
            if (req.url.path.endsWith('/auth/login')) {
              return _json({
                'user': {'id': 'u1', 'name': 'Rina', 'email': 'r@x.com'},
                'token': 'T',
              });
            }
            return _json({'message': 'x'}, 401);
          }),
        );
        final vm = AuthViewModel(repo);
        await Future<void>.delayed(Duration.zero); // restore() selesai
        expect(await vm.login('r@x.com', 'abc12345'), true);
        expect(vm.isLoggedIn, true);

        SessionEvents.notifyExpired();
        await Future<void>.delayed(Duration.zero);
        expect(vm.isLoggedIn, false);
        expect(vm.error, contains('Sesi berakhir'));
        vm.dispose();
      },
    );

    test(
      'server mati saat membuka aplikasi: alasan tampil di layar login',
      () async {
        final repo = ApiAuthRepository(
          client: MockClient((req) async => throw http.ClientException('x')),
        );
        final vm = AuthViewModel(repo);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(vm.restored, true);
        expect(vm.isLoggedIn, false);
        expect(vm.error, contains('Tidak bisa terhubung'));
        vm.dispose();
      },
    );
  });
}
