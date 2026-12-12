import 'dart:io';

import 'package:flutter_application_1/core/constants/activity_data.dart';
import 'package:flutter_application_1/core/constants/emotions.dart';
import 'package:flutter_application_1/core/utils/activity_recommender.dart';
import 'package:flutter_application_1/models/activity.dart';
import 'package:flutter_application_1/models/mood_entry.dart';
import 'package:flutter_application_1/repositories/activity_repository.dart';
import 'package:flutter_application_1/viewmodels/activity_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

MoodEntry entry(List<String> emotions, int intensity) {
  final now = DateTime(2026, 11, 29, 10);
  return MoodEntry(
    id: 'daily_20261129',
    entryType: 'daily',
    emotions: emotions,
    intensity: intensity,
    triggers: const ['personal'],
    dateKey: '2026-11-29',
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Katalog aktivitas', () {
    test(
      'setiap aktivitas punya ilustrasi lokal yang ada di folder assets',
      () {
        for (final a in ActivityData.all) {
          expect(
            File(a.assetPath).existsSync(),
            isTrue,
            reason: 'aset hilang: ${a.assetPath}',
          );
        }
      },
    );

    test('data lengkap dan id unik', () {
      final ids = ActivityData.all.map((a) => a.id).toSet();
      expect(ids.length, ActivityData.all.length);
      for (final a in ActivityData.all) {
        expect(a.steps, isNotEmpty, reason: a.id);
        expect(a.benefits, isNotEmpty, reason: a.id);
        expect(a.minutes, greaterThan(0), reason: a.id);
        expect(a.reasonDefault, isNotEmpty, reason: a.id);
        ActivityData.categoryById(a.categoryId); // tidak melempar
      }
    });

    test('semua aktivitas di aturan rekomendasi ada di katalog', () {
      for (final emotion in ActivityRecommender.plans.entries) {
        for (final level in emotion.value.entries) {
          for (final id in level.value) {
            expect(
              ActivityData.byId(id),
              isNotNull,
              reason: '${emotion.key}/${level.key}: $id',
            );
          }
        }
      }
    });
  });

  group('Rekomendasi berbasis aturan', () {
    test(
      'kedelapan perasaan di semua intensitas menghasilkan 2-4 rekomendasi',
      () {
        for (final e in Emotions.all) {
          for (var i = 1; i <= 5; i++) {
            final recs = ActivityRecommender.recommend([e.id], i);
            expect(
              recs.length,
              inInclusiveRange(2, 4),
              reason: '${e.id} intensitas $i',
            );
            expect(recs.map((r) => r.activity.id).toSet().length, recs.length);
            for (final r in recs) {
              expect(r.reason, isNotEmpty);
            }
          }
        }
      },
    );

    test('marah intensitas 2: menulis jurnal atau stretching didahulukan', () {
      final ids = ActivityRecommender.recommend([
        'angry',
      ], 2).map((r) => r.activity.id).toList();
      expect(ids.first, 'journal');
      expect(ids, contains('stretch'));
    });

    test('marah intensitas 5: ambil jeda dan napas diprioritaskan, tanpa tindakan berat', () {
      final recs = ActivityRecommender.recommend(['angry'], 5);
      expect(recs.first.activity.id, 'pause');
      expect(recs.length, 3);
      expect(recs.map((r) => r.activity.id), isNot(contains('friends')));
    });

    test(
      'perasaan kuat/lelah tidak menyarankan aktivitas bertenaga tinggi',
      () {
        final high = ActivityRecommender.recommend(['happy'], 5, limit: 8);
        expect(high.map((r) => r.activity.id), isNot(contains('friends')));
        final tired = ActivityRecommender.recommend(
          ['happy', 'tired'],
          2,
          limit: 8,
        );
        expect(tired.map((r) => r.activity.id), isNot(contains('friends')));
      },
    );

    test(
      'beberapa perasaan digabung tanpa duplikat dan dibatasi jumlahnya',
      () {
        final recs = ActivityRecommender.recommend([
          'anxious',
          'tired',
          'sad',
        ], 3);
        final ids = recs.map((r) => r.activity.id).toList();
        expect(ids.toSet().length, ids.length);
        expect(ids.length, lessThanOrEqualTo(4));
        expect(ids.length, greaterThanOrEqualTo(2));
      },
    );

    test(
      'intensitas tinggi menambah pesan agar pelan-pelan dan boleh berhenti',
      () {
        final recs = ActivityRecommender.recommend(['sad'], 5);
        expect(recs.first.reason.contains('berhenti kapan pun'), isTrue);
      },
    );

    test('input kosong atau tidak dikenal tidak menyebabkan error', () {
      expect(ActivityRecommender.recommend([], 3), isEmpty);
      expect(ActivityRecommender.recommend(['xyz'], 3), isEmpty);
    });
  });

  group('Feedback check-in', () {
    test('headline memuat perasaan dan intensitas', () {
      final fb = ActivityRecommender.feedbackFor(entry(['angry'], 4));
      expect(fb.headline, 'Kamu sedang merasa Marah dengan intensitas 4/5.');
      expect(fb.message.contains('kesal'), isTrue);
      expect(fb.primary, isNotNull);
      expect(fb.intensityNote.contains('tenaga profesional'), isTrue);
    });

    test('beberapa perasaan digabung dalam kalimat dan memakai feedback paling relevan', () {
      final fb = ActivityRecommender.feedbackFor(entry(['happy', 'tired'], 3));
      expect(fb.headline.contains('Senang dan Lelah'), isTrue);
      expect(fb.message.contains('istirahat'), isTrue);
    });

    test('setiap perasaan punya kalimat feedback', () {
      for (final e in Emotions.all) {
        final fb = ActivityRecommender.feedbackFor(entry([e.id], 3));
        expect(fb.message, isNotEmpty, reason: e.id);
      }
    });
  });

  group('Status dan riwayat aktivitas', () {
    Future<ActivityViewModel> newVm(String user) async {
      final vm = ActivityViewModel(ActivityRepository());
      await vm.switchUser(user);
      return vm;
    }

    test(
      'belum dicoba -> sedang dilakukan -> selesai, tanpa catatan ganda',
      () async {
        final vm = await newVm('a@mail.com');
        expect(vm.statusOf('walk', 'daily_1'), ActivityStatus.notTried);

        await vm.start('walk', 'daily_1');
        expect(vm.statusOf('walk', 'daily_1'), ActivityStatus.inProgress);
        await vm.start('walk', 'daily_1'); // klik ulang
        expect(vm.logs.length, 1);

        await vm.complete('walk', 'daily_1');
        expect(vm.statusOf('walk', 'daily_1'), ActivityStatus.done);
        expect(vm.logs.length, 1);
        expect(vm.logFor('walk', 'daily_1')!.completedAt, isNotNull);
        expect(vm.logFor('walk', 'daily_1')!.moodEntryId, 'daily_1');
      },
    );

    test('tandai selesai langsung tanpa mulai tetap tercatat', () async {
      final vm = await newVm('a@mail.com');
      await vm.complete('breathing', 'daily_1');
      expect(vm.statusOf('breathing', 'daily_1'), ActivityStatus.done);
    });

    test(
      'perasaan setelah aktivitas hanya dari pengguna dan tidak otomatis',
      () async {
        final vm = await newVm('a@mail.com');
        await vm.complete('walk', 'daily_1');
        expect(vm.logFor('walk', 'daily_1')!.afterFeeling, isNull);

        final id = vm.logFor('walk', 'daily_1')!.id;
        await vm.saveAfterFeeling(
          id,
          feeling: 'calm',
          note: '  lebih ringan  ',
        );
        final log = vm.logFor('walk', 'daily_1')!;
        expect(log.afterFeeling, 'calm');
        expect(log.afterNote, 'lebih ringan');
      },
    );

    test(
      'riwayat dan aktivitas tersimpan bertahan setelah dibuka ulang, per akun',
      () async {
        final a = await newVm('a@mail.com');
        await a.complete('walk', 'daily_1');
        await a.toggleSaved('music');

        final reopened = await newVm('a@mail.com');
        expect(reopened.statusOf('walk', 'daily_1'), ActivityStatus.done);
        expect(reopened.isSaved('music'), isTrue);

        final other = await newVm('b@mail.com');
        expect(other.logs, isEmpty);
        expect(other.isSaved('music'), isFalse);
      },
    );

    test('statistik: jumlah selesai dan aktivitas paling sering', () async {
      final vm = await newVm('a@mail.com');
      await vm.complete('walk', 'c1');
      await Future<void>.delayed(const Duration(milliseconds: 2));
      await vm.complete('walk', 'c2');
      await Future<void>.delayed(const Duration(milliseconds: 2));
      await vm.complete('music', 'c3');
      await vm.start('rest', 'c4'); // belum selesai, tidak dihitung

      final from = DateTime.now().subtract(const Duration(days: 1));
      expect(vm.completedSince(from).length, 3);
      expect(vm.mostFrequentSince(from), 'walk');
      expect(vm.countOf('walk', from), 2);
    });

    test('simpan dan hapus dari tersimpan (toggle)', () async {
      final vm = await newVm('a@mail.com');
      await vm.toggleSaved('nap');
      expect(vm.isSaved('nap'), isTrue);
      await vm.toggleSaved('nap');
      expect(vm.isSaved('nap'), isFalse);
    });
  });
}
