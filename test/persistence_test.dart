import 'package:flutter_application_1/models/journal.dart';
import 'package:flutter_application_1/models/reflection.dart';
import 'package:flutter_application_1/models/reminder.dart';
import 'package:flutter_application_1/repositories/auth_repository.dart';
import 'package:flutter_application_1/repositories/journal_repository.dart';
import 'package:flutter_application_1/repositories/reflection_repository.dart';
import 'package:flutter_application_1/repositories/reminder_repository.dart';
import 'package:flutter_application_1/services/export_service.dart';
import 'package:flutter_application_1/services/notification_service.dart';
import 'package:flutter_application_1/viewmodels/reminder_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Notifikasi palsu untuk menguji logika jadwal tanpa perangkat.
class FakeNotifications implements NotificationService {
  FakeNotifications({this.permission = true});
  final bool permission;
  int scheduled = 0;
  int cancelled = 0;
  Reminder? last;

  @override
  bool get isAvailable => true;
  @override
  Future<bool> requestPermission() async => permission;
  @override
  Future<bool> scheduleDaily(Reminder reminder) async {
    scheduled++;
    last = reminder;
    return true;
  }

  @override
  Future<void> cancel() async => cancelled++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Journal journal(String id, String title, DateTime at, {String? mood}) =>
      Journal(
        id: id,
        title: title,
        content: 'isi $title',
        moodEntryId: mood,
        createdAt: at,
        updatedAt: at,
      );

  group('Jurnal persisten per akun', () {
    test(
      'tersimpan setelah dibuka ulang, terurut terbaru, referensi mood terjaga',
      () async {
        final a = JournalRepository();
        await a.switchUser('a@mail.com');
        await a.save(journal('1', 'lama', DateTime(2026, 1, 1)));
        await a.save(
          journal('2', 'baru', DateTime(2026, 2, 1), mood: 'daily_20260201'),
        );

        final b = JournalRepository(); // "buka ulang aplikasi"
        await b.switchUser('a@mail.com');
        final list = await b.getAll();
        expect(list.map((j) => j.id), ['2', '1']);
        expect(list.first.moodEntryId, 'daily_20260201');
      },
    );

    test('edit dan hapus tersimpan; akun lain tidak melihat data', () async {
      final repo = JournalRepository();
      await repo.switchUser('a@mail.com');
      await repo.save(journal('1', 'judul', DateTime(2026, 1, 1)));
      await repo.save(journal('1', 'judul diubah', DateTime(2026, 1, 1)));
      expect((await repo.getAll()).single.title, 'judul diubah');

      await repo.switchUser('b@mail.com');
      expect(await repo.getAll(), isEmpty);

      await repo.switchUser('a@mail.com');
      await repo.delete('1');
      final again = JournalRepository();
      await again.switchUser('a@mail.com');
      expect(await again.getAll(), isEmpty);
    });
  });

  group('Refleksi dan pengingat persisten', () {
    test('refleksi tersimpan beserta tanggal dan waktu', () async {
      final at = DateTime(2026, 3, 5, 21, 30);
      final a = ReflectionRepository();
      await a.switchUser('a@mail.com');
      await a.save(
        Reflection(
          id: 'r1',
          questionId: 'q',
          question: 'Apa?',
          answer: 'Ini',
          dateKey: '2026-03-05',
          createdAt: at,
          updatedAt: at,
        ),
      );

      final b = ReflectionRepository();
      await b.switchUser('a@mail.com');
      final r = (await b.getAll()).single;
      expect(r.answer, 'Ini');
      expect(r.createdAt, at);

      await b.switchUser('lain@mail.com');
      expect(await b.getAll(), isEmpty);
    });

    test('pengaturan pengingat tersimpan per akun', () async {
      final a = ReminderRepository();
      await a.switchUser('a@mail.com');
      await a.save(const Reminder(isEnabled: true, hour: 7, minute: 45));

      final b = ReminderRepository();
      await b.switchUser('a@mail.com');
      final r = await b.get();
      expect(r.isEnabled, isTrue);
      expect(r.hour, 7);
      expect(r.minute, 45);

      await b.switchUser('lain@mail.com');
      expect((await b.get()).isEnabled, isFalse);
    });
  });

  group('ReminderViewModel dan notifikasi', () {
    test(
      'aktif menjadwalkan, ubah jam menjadwalkan ulang, nonaktif membatalkan',
      () async {
        final fake = FakeNotifications();
        final vm = ReminderViewModel(ReminderRepository(), fake);
        await vm.switchUser('a@mail.com');

        expect(await vm.setEnabled(true), isNull);
        expect(vm.isScheduled, isTrue);
        expect(fake.scheduled, 1);

        await vm.setTime(6, 15);
        expect(fake.scheduled, 2);
        expect(fake.last!.hour, 6);
        expect(fake.last!.minute, 15);

        await vm.setEnabled(false);
        expect(fake.cancelled, greaterThanOrEqualTo(1));
        expect(vm.isScheduled, isFalse);
      },
    );

    test('izin ditolak: pengingat tidak diaktifkan dan ada pesan', () async {
      final fake = FakeNotifications(permission: false);
      final vm = ReminderViewModel(ReminderRepository(), fake);
      await vm.switchUser('a@mail.com');
      final msg = await vm.setEnabled(true);
      expect(msg, isNotNull);
      expect(vm.reminder.isEnabled, isFalse);
      expect(fake.scheduled, 0);
    });

    test('keluar sesi membatalkan jadwal akun sebelumnya', () async {
      final fake = FakeNotifications();
      final vm = ReminderViewModel(ReminderRepository(), fake);
      await vm.switchUser('a@mail.com');
      await vm.setEnabled(true);
      final before = fake.cancelled;
      await vm.switchUser(null);
      expect(fake.cancelled, greaterThan(before));
    });

    test(
      'tanpa dukungan notifikasi: status tidak berpura-pura terjadwal',
      () async {
        final vm = ReminderViewModel(ReminderRepository()); // Noop
        await vm.switchUser('a@mail.com');
        await vm.setEnabled(true);
        expect(vm.notificationsAvailable, isFalse);
        expect(vm.isScheduled, isFalse);
      },
    );
  });

  group('AuthRepository lokal', () {
    test('registrasi: password tidak disimpan sebagai teks biasa', () async {
      final repo = AuthRepository();
      await repo.register('Budi', 'Budi@Mail.com', 'rahasia123');
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString('auth_accounts_v1')!;
      expect(stored.contains('rahasia123'), isFalse);
      expect(stored.contains('budi@mail.com'), isTrue);
    });

    test('login benar/salah, email tidak valid, dan email ganda', () async {
      final repo = AuthRepository();
      await repo.register('Budi', 'budi@mail.com', 'rahasia123');

      expect((await repo.login('budi@mail.com', 'rahasia123')).name, 'Budi');
      await expectLater(
        repo.login('budi@mail.com', 'salah!'),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        repo.login('bukan-email', 'rahasia123'),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        repo.register('X', 'budi@mail.com', 'rahasia123'),
        throwsA(isA<AuthException>()),
      );
    });

    test(
      'sesi dipulihkan setelah dibuka ulang dan dihapus saat logout',
      () async {
        final a = AuthRepository();
        await a.register('Budi', 'budi@mail.com', 'rahasia123');

        final reopened = AuthRepository();
        expect((await reopened.restoreSession())?.email, 'budi@mail.com');

        await reopened.logout();
        expect(await AuthRepository().restoreSession(), isNull);

        // Akun tetap ada dan bisa login lagi.
        expect(
          (await AuthRepository().login('budi@mail.com', 'rahasia123')).name,
          'Budi',
        );
      },
    );

    test('akun demo tersedia dan nama bisa diubah permanen', () async {
      final repo = AuthRepository();
      final user = await repo.login(
        AuthRepository.demoEmail,
        AuthRepository.demoPassword,
      );
      await repo.updateName(user.id, 'Nama Baru');
      final again = await AuthRepository().login(
        AuthRepository.demoEmail,
        AuthRepository.demoPassword,
      );
      expect(again.name, 'Nama Baru');
    });

    test('hapus akun menghapus akun dan sesi', () async {
      final repo = AuthRepository();
      final user = await repo.register('Budi', 'budi@mail.com', 'rahasia123');
      await repo.deleteAccount(user.id);
      expect(await AuthRepository().restoreSession(), isNull);
      await expectLater(
        AuthRepository().login('budi@mail.com', 'rahasia123'),
        throwsA(isA<AuthException>()),
      );
    });

    test('reset password tidak berpura-pura berhasil', () async {
      await expectLater(
        AuthRepository().sendPasswordReset('a@mail.com'),
        throwsA(isA<AuthException>()),
      );
    });
  });

  test('ekspor hanya memuat data yang diberikan (akun aktif)', () {
    final json = ExportService.buildJson(
      name: 'Budi',
      email: 'budi@mail.com',
      moods: const [],
      journals: [journal('1', 'Rahasia Budi', DateTime(2026, 1, 1))],
      reflections: const [],
      now: DateTime(2026, 1, 2),
    );
    expect(json.contains('Rahasia Budi'), isTrue);
    expect(json.contains('budi@mail.com'), isTrue);
    expect(json.contains('demo@mymindspace.com'), isFalse);
  });
}
