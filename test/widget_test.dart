import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/utils/date_utils.dart';
import 'package:flutter_application_1/core/utils/insight_calculator.dart';
import 'package:flutter_application_1/core/utils/validators.dart';
import 'package:flutter_application_1/core/constants/app_strings.dart';
import 'package:flutter_application_1/core/constants/reflection_questions.dart';
import 'package:flutter_application_1/models/mood_entry.dart';
import 'package:flutter_application_1/repositories/mood_repository.dart';
import 'package:flutter_application_1/viewmodels/daily_checkin_viewmodel.dart';
import 'package:flutter_application_1/viewmodels/mood_viewmodel.dart';

// Tes logika murni (tanpa UI) agar cepat dan tidak butuh jaringan/font.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Validators', () {
    test('email', () {
      expect(Validators.email('rina@mail.com'), isNull);
      expect(Validators.email('rina@mail'), isNotNull);
      expect(Validators.email(''), isNotNull);
    });

    test('password minimal 6 karakter', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });

    test('nama 2-50 karakter', () {
      expect(Validators.name('R'), isNotNull);
      expect(Validators.name('Rina'), isNull);
      expect(Validators.name('a' * 51), isNotNull);
    });
  });

  group('AppDateUtils', () {
    test('dateKey dan dailyEntryId', () {
      final d = DateTime(2026, 11, 23);
      expect(AppDateUtils.dateKey(d), '2026-11-23');
      expect(AppDateUtils.dailyEntryId(d), 'daily_20261123');
    });

    test('awal minggu = Senin', () {
      // 27 Nov 2026 adalah hari Jumat -> Senin 23 Nov 2026
      expect(
        AppDateUtils.startOfWeek(DateTime(2026, 11, 27)),
        DateTime(2026, 11, 23),
      );
    });
  });

  group('InsightCalculator', () {
    MoodEntry entry(
      String id,
      DateTime at,
      List<String> emotions,
      int intensity,
      List<String> triggers,
    ) => MoodEntry(
      id: id,
      entryType: 'quick',
      emotions: emotions,
      intensity: intensity,
      triggers: triggers,
      dateKey: AppDateUtils.dateKey(at),
      createdAt: at,
      updatedAt: at,
    );

    test('menghitung emosi teratas dan rata-rata intensitas', () {
      final now = DateTime(2026, 11, 27, 12);
      final data = InsightCalculator.calculate(
        [
          entry(
            'a',
            DateTime(2026, 11, 27, 8),
            ['anxious', 'tired'],
            4,
            ['academic'],
          ),
          entry(
            'b',
            DateTime(2026, 11, 26, 9),
            ['anxious'],
            2,
            ['academic', 'work'],
          ),
          entry('c', DateTime(2026, 11, 25, 9), ['happy'], 3, ['social']),
        ],
        7,
        now: now,
      );

      expect(data.total, 3);
      expect(data.topEmotionId, 'anxious');
      expect(data.emotionCounts['anxious'], 2);
      expect(data.topTriggerId, 'academic');
      expect(data.average, closeTo(3.0, 0.0001));
      expect(data.daily.length, 7);
    });

    test('periode kosong tidak error', () {
      final data = InsightCalculator.calculate(
        [],
        7,
        now: DateTime(2026, 11, 27),
      );
      expect(data.total, 0);
      expect(data.average, isNull);
      expect(data.topEmotionId, isNull);
    });
  });

  group('Teks dan konstanta', () {
    test('sapaan sesuai jam', () {
      expect(AppDateUtils.greeting(DateTime(2026, 11, 27, 8)), 'Selamat pagi');
      expect(
        AppDateUtils.greeting(DateTime(2026, 11, 27, 13)),
        'Selamat siang',
      );
      expect(AppDateUtils.greeting(DateTime(2026, 11, 27, 16)), 'Selamat sore');
      expect(
        AppDateUtils.greeting(DateTime(2026, 11, 27, 21)),
        'Selamat malam',
      );
    });

    test('pertanyaan refleksi konsisten untuk tanggal yang sama', () {
      final d = DateTime(2026, 11, 27);
      expect(
        ReflectionQuestions.forDate(d).id,
        ReflectionQuestions.forDate(d).id,
      );
    });

    test('catatan intensitas 5 dengan emosi berat dihitung', () {
      final now = DateTime(2026, 11, 27, 12);
      MoodEntry e(String id, int day, String emotion, int intensity) =>
          MoodEntry(
            id: id,
            entryType: 'quick',
            emotions: [emotion],
            intensity: intensity,
            triggers: const ['personal'],
            dateKey: AppDateUtils.dateKey(DateTime(2026, 11, day)),
            createdAt: DateTime(2026, 11, day, 9),
            updatedAt: DateTime(2026, 11, day, 9),
          );
      final data = InsightCalculator.calculate(
        [
          e('a', 27, 'sad', 5),
          e('b', 26, 'anxious', 5),
          e('c', 25, 'happy', 5),
        ],
        7,
        now: now,
      );
      expect(data.heavyHighCount, 2);
    });
  });

  group('Daily Check-in', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<MoodViewModel> newVm(String user) async {
      final vm = MoodViewModel(MoodRepository());
      await vm.switchUser(user);
      return vm;
    }

    test(
      'menyimpan lalu mengubah daily hari ini tidak membuat duplikat',
      () async {
        final vm = await newVm('a@mail.com');
        expect(vm.todayDaily, isNull);

        var err = await vm.saveEntry(
          entryType: 'daily',
          emotions: ['happy'],
          intensity: 3,
          triggers: ['personal'],
        );
        expect(err, isNull);
        expect(vm.todayDaily, isNotNull);

        err = await vm.saveEntry(
          entryType: 'daily',
          emotions: ['sad', 'tired'],
          intensity: 4,
          triggers: ['academic'],
          note: 'berubah',
        );
        expect(err, isNull);

        final dailies = vm.entries.where((e) => e.isDaily).toList();
        expect(dailies.length, 1);
        expect(dailies.first.emotions, ['sad', 'tired']);
        expect(dailies.first.intensity, 4);
        expect(dailies.first.note, 'berubah');
      },
    );

    test('check-in cepat tidak mengganggu daily', () async {
      final vm = await newVm('a@mail.com');
      await vm.saveEntry(
        entryType: 'daily',
        emotions: ['calm'],
        intensity: 2,
        triggers: ['work'],
      );
      await vm.saveEntry(
        entryType: 'quick',
        emotions: ['angry'],
        intensity: 5,
        triggers: ['work'],
      );
      expect(vm.entries.length, 2);
      expect(vm.entries.where((e) => e.isDaily).length, 1);
    });

    test(
      'status daily tersimpan setelah aplikasi dibuka ulang (per akun)',
      () async {
        final vm1 = await newVm('a@mail.com');
        await vm1.saveEntry(
          entryType: 'daily',
          emotions: ['happy'],
          intensity: 3,
          triggers: ['social'],
        );

        // "Buka ulang aplikasi": ViewModel dan repository baru, akun yang sama.
        final vm2 = await newVm('a@mail.com');
        expect(vm2.todayDaily, isNotNull);
        expect(vm2.todayDaily!.emotions, ['happy']);

        // Akun lain tidak melihat data akun pertama.
        final vm3 = await newVm('b@mail.com');
        expect(vm3.todayDaily, isNull);
      },
    );

    test(
      'DailyCheckinViewModel: pending hanya jika belum check-in hari ini',
      () {
        final d = DailyCheckinViewModel();
        expect(d.ready, isFalse);
        d.evaluate(hasTodayDaily: false);
        expect(d.ready, isTrue);
        expect(d.pending, isTrue);
        d.markDone();
        expect(d.pending, isFalse);
        d.evaluate(hasTodayDaily: true);
        expect(d.pending, isFalse);
        d.reset();
        expect(d.ready, isFalse);
      },
    );
  });

  test('tagline aplikasi persis sesuai permintaan', () {
    expect(AppStrings.tagline, 'Understand Your Feelings, One Day at a Time.');
    expect(AppStrings.appName, 'myMindSpace');
  });

  group('Statistik Dashboard', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<MoodViewModel> newVm() async {
      final vm = MoodViewModel(MoodRepository());
      await vm.switchUser('stat@mail.com');
      return vm;
    }

    Future<void> checkin(
      MoodViewModel vm,
      int intensity,
      List<String> emotions,
    ) async {
      final err = await vm.saveEntry(
        entryType: 'quick',
        emotions: emotions,
        intensity: intensity,
        triggers: ['personal'],
      );
      expect(err, isNull);
    }

    test('belum ada data: jumlah 0 dan rata-rata null', () async {
      final vm = await newVm();
      final today = DateTime.now();
      final s = vm.statsBetween(today, today);
      expect(s.count, 0);
      expect(s.average, isNull);
    });

    test('contoh dari revisi: 3 -> 3.0, 5 -> 4.0, 4 -> 4.0', () async {
      final vm = await newVm();
      final today = DateTime.now();

      await checkin(vm, 3, ['happy']);
      var s = vm.statsBetween(today, today);
      expect(s.count, 1);
      expect(s.average!.toStringAsFixed(1), '3.0');

      await checkin(vm, 5, ['sad']);
      s = vm.statsBetween(today, today);
      expect(s.count, 2);
      expect(s.average!.toStringAsFixed(1), '4.0');

      await checkin(vm, 4, ['calm']);
      s = vm.statsBetween(today, today);
      expect(s.count, 3);
      expect(s.average!.toStringAsFixed(1), '4.0');
    });

    test(
      'satu sesi dengan banyak perasaan tetap dihitung satu check-in',
      () async {
        final vm = await newVm();
        final today = DateTime.now();
        await checkin(vm, 2, ['happy', 'calm', 'tired']);
        expect(vm.statsBetween(today, today).count, 1);
      },
    );

    test('filter periode memakai tanggal entri', () async {
      final repo = MoodRepository();
      await repo.switchUser('p@mail.com');
      final now = DateTime.now();
      MoodEntry at(String id, DateTime d, int intensity) => MoodEntry(
        id: id,
        entryType: 'quick',
        emotions: const ['happy'],
        intensity: intensity,
        triggers: const ['personal'],
        dateKey: AppDateUtils.dateKey(d),
        createdAt: d,
        updatedAt: d,
      );
      final today = AppDateUtils.startOfDay(now);
      await repo.save(at('a', now, 2));
      await repo.save(
        at('b', DateTime(today.year, today.month, today.day - 3, 9), 4),
      );
      await repo.save(
        at('c', DateTime(today.year, today.month, today.day - 20, 9), 5),
      );

      final vm = MoodViewModel(repo);
      await vm.load();
      final weekStart = DateTime(today.year, today.month, today.day - 6);

      expect(vm.statsBetween(today, today).count, 1); // Hari
      final week = vm.statsBetween(weekStart, today); // 7 hari terakhir
      expect(week.count, 2);
      expect(week.average!.toStringAsFixed(1), '3.0');
    });

    test('data tidak valid diabaikan dari rata-rata', () {
      final now = DateTime.now();
      MoodEntry e(int intensity, List<String> emotions) => MoodEntry(
        id: '$intensity${emotions.length}',
        entryType: 'quick',
        emotions: emotions,
        intensity: intensity,
        triggers: const ['other'],
        dateKey: AppDateUtils.dateKey(now),
        createdAt: now,
        updatedAt: now,
      );
      final avg = MoodViewModel.average([
        e(4, ['happy']),
        e(9, ['happy']),
        e(3, []),
      ]);
      expect(avg, 4.0);
    });
  });
}
