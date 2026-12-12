import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/activity_data.dart';
import '../../core/constants/emotions.dart';
import '../../core/constants/triggers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/insight_calculator.dart';
import '../../viewmodels/activity_viewmodel.dart';
import '../../viewmodels/insights_viewmodel.dart';
import '../../viewmodels/mood_viewmodel.dart';
import '../../viewmodels/nav_viewmodel.dart';
import '../../widgets/activity_card.dart';
import '../../widgets/emotion_face.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/page_header.dart';
import '../../widgets/section_title.dart';
import '../../widgets/segmented_pills.dart';
import '../../widgets/soft_card.dart';

/// Insight deskriptif dari catatan pengguna.
/// Hanya menampilkan statistik; tidak membuat kesimpulan sebab-akibat/diagnosis.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mood = context.watch<MoodViewModel>();
    final vm = context.watch<InsightsViewModel>();

    if (mood.loading) return const LoadingView();
    if (mood.error != null) {
      return ErrorState(message: mood.error!, onRetry: mood.load);
    }

    final data = vm.build(mood.entries);
    final periodText = vm.days == 7 ? '7 hari' : '30 hari';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        const PageHeader(light: 'Insight', bold: 'Mood-mu'),
        const SizedBox(height: AppDimens.headerGap),
        SegmentedPills(
          labels: const ['7 hari terakhir', '30 hari terakhir'],
          selectedIndex: vm.periodIndex,
          onChanged: vm.setPeriod,
        ),
        if (data.total < 3) ...[
          const SizedBox(height: 32),
          EmptyState(
            icon: Icons.insights_outlined,
            title: 'Datanya belum cukup',
            message:
                'Lakukan minimal 3 check-in dalam $periodText terakhir untuk melihat pola perasaanmu.',
            actionLabel: 'Check-in sekarang',
            onAction: () => context.read<NavViewModel>().go(1),
          ),
        ] else ...[
          const SizedBox(height: 16),
          _SummaryGrid(data: data, periodText: periodText),
          const SectionTitle('Perubahan intensitas'),
          SoftCard(
            padding: const EdgeInsets.fromLTRB(12, 16, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 6, bottom: 12),
                  child: Text(
                    'Rata-rata intensitas per hari (skala 1-5)',
                    style: AppText.caption,
                  ),
                ),
                SizedBox(height: 200, child: _IntensityLineChart(data: data)),
              ],
            ),
          ),
          const SectionTitle('Distribusi perasaan'),
          SoftCard(
            child: _RankedBars(
              items: [
                for (final e in Emotions.all)
                  if ((data.emotionCounts[e.id] ?? 0) > 0)
                    _BarItem(
                      label: e.label,
                      count: data.emotionCounts[e.id]!,
                      color: e.faceColor,
                      leading: EmotionFace(emotion: e, size: 28),
                    ),
              ],
            ),
          ),
          const SectionTitle('Hal yang sering terkait'),
          SoftCard(
            child: _RankedBars(
              items: [
                for (final t in Triggers.all)
                  if ((data.triggerCounts[t.id] ?? 0) > 0)
                    _BarItem(
                      label: t.label,
                      count: data.triggerCounts[t.id]!,
                      color: AppColors.skyDeep,
                      leading: Icon(t.icon, size: 22, color: AppColors.skyDeep),
                    ),
              ],
            ),
          ),
          const SectionTitle('Statistik mingguan dan bulanan'),
          _CompareCard(
            title: 'Minggu ini',
            current: data.thisWeek,
            previous: data.lastWeek,
            previousLabel: 'minggu lalu',
          ),
          const SizedBox(height: 12),
          _CompareCard(
            title: 'Bulan ini',
            current: data.thisMonth,
            previous: data.lastMonth,
            previousLabel: 'bulan lalu',
          ),
          const SectionTitle('Aktivitas self-care'),
          _ActivityInsight(days: vm.days, periodText: periodText),
          const SectionTitle('Ringkasan dari catatanmu'),
          _InsightSentences(data: data, periodText: periodText),
          if (data.heavyHighCount >= 3) ...[
            const SizedBox(height: 12),
            const InfoBanner(
              title: 'Pelan-pelan saja',
              message:
                  'Beberapa catatanmu menunjukkan perasaan yang berat dan sangat kuat. '
                  'Kalau terasa terlalu berat, pertimbangkan bercerita kepada orang yang '
                  'kamu percaya atau tenaga profesional.',
              kind: BannerKind.warning,
            ),
          ],
          const SizedBox(height: 16),
          const Text(
            'Insight dihitung hanya dari data yang kamu catat. Ini bukan diagnosis '
            'dan tidak menjelaskan penyebab perasaanmu.',
            style: AppText.caption,
          ),
        ],
      ],
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.data, required this.periodText});
  final InsightData data;
  final String periodText;

  @override
  Widget build(BuildContext context) {
    final topId = data.topEmotionId;
    final top = topId == null ? null : Emotions.byId(topId);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Tile(
              color: AppColors.primary,
              textColor: Colors.white,
              title: 'Check-in',
              value: '${data.total}',
              caption: 'dalam $periodText',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _Tile(
              color: AppColors.butter,
              textColor: AppColors.ink,
              title: 'Rata-rata',
              value: data.average == null
                  ? '-'
                  : data.average!.toStringAsFixed(1),
              caption: 'intensitas (1-5)',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _Tile(
              color: AppColors.skyBlue,
              textColor: AppColors.ink,
              title: 'Paling sering',
              value: top?.label ?? '-',
              caption: top == null ? '' : '${data.emotionCounts[top.id]} kali',
              small: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.color,
    required this.textColor,
    required this.title,
    required this.value,
    required this.caption,
    this.small = false,
  });

  final Color color;
  final Color textColor;
  final String title;
  final String value;
  final String caption;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: textColor,
                fontSize: small ? 20 : 30,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            style: TextStyle(color: textColor.withAlpha(220), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _IntensityLineChart extends StatelessWidget {
  const _IntensityLineChart({required this.data});
  final InsightData data;

  @override
  Widget build(BuildContext context) {
    final n = data.daily.length;
    final spots = <FlSpot>[
      for (var i = 0; i < n; i++)
        if (data.daily[i].average != null)
          FlSpot(i.toDouble(), data.daily[i].average!),
    ];
    const labelStyle = TextStyle(fontSize: 11, color: AppColors.inkSoft);

    Widget bottomLabel(double value, TitleMeta meta) {
      final i = value.toInt();
      if (i < 0 || i >= n) return const SizedBox.shrink();
      final show = n <= 7 || i % 5 == 0 || i == n - 1;
      if (!show) return const SizedBox.shrink();
      final d = data.daily[i].day;
      final text = n <= 7
          ? AppDateUtils.formatWeekdayShort(d)
          : '${d.day}/${d.month}';
      return SideTitleWidget(
        meta: meta,
        child: Text(text, style: labelStyle),
      );
    }

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (n - 1).toDouble(),
        minY: 1,
        maxY: 5,
        gridData: const FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1,
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: 1,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text(value.toInt().toString(), style: labelStyle),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: 1,
              getTitlesWidget: bottomLabel,
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            preventCurveOverShooting: true,
            color: AppColors.primary,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.primary.withAlpha(40),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarItem {
  const _BarItem({
    required this.label,
    required this.count,
    required this.color,
    required this.leading,
  });
  final String label;
  final int count;
  final Color color;
  final Widget leading;
}

/// Daftar batang horizontal berurutan. Label dan angka selalu tampil sehingga
/// grafik bisa dibaca tanpa hanya mengandalkan warna.
class _RankedBars extends StatelessWidget {
  const _RankedBars({required this.items});
  final List<_BarItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Text('Belum ada data.', style: AppText.bodySoft);
    }
    final sorted = [...items]..sort((a, b) => b.count.compareTo(a.count));
    final maxCount = sorted.first.count;

    return Column(
      children: [
        for (final item in sorted)
          Semantics(
            label: '${item.label}, ${item.count} kali',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  SizedBox(width: 30, child: Center(child: item.leading)),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 92,
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) => Stack(
                        children: [
                          Container(
                            height: 12,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          Container(
                            height: 12,
                            width: box.maxWidth * (item.count / maxCount),
                            decoration: BoxDecoration(
                              color: item.color,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${item.count}',
                      textAlign: TextAlign.right,
                      style: AppText.title.copyWith(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _CompareCard extends StatelessWidget {
  const _CompareCard({
    required this.title,
    required this.current,
    required this.previous,
    required this.previousLabel,
  });

  final String title;
  final int current;
  final int previous;
  final String previousLabel;

  @override
  Widget build(BuildContext context) {
    final diff = current - previous;
    final String change;
    if (previous == 0 && current == 0) {
      change = 'Belum ada catatan.';
    } else if (diff == 0) {
      change = 'Sama dengan $previousLabel ($previous check-in).';
    } else if (diff > 0) {
      change = 'Naik $diff dibanding $previousLabel ($previous check-in).';
    } else {
      change = 'Turun ${-diff} dibanding $previousLabel ($previous check-in).';
    }
    return SoftCard(
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$current',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$title: $current check-in', style: AppText.title),
                const SizedBox(height: 2),
                Text(change, style: AppText.bodySoft.copyWith(fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightSentences extends StatelessWidget {
  const _InsightSentences({required this.data, required this.periodText});
  final InsightData data;
  final String periodText;

  @override
  Widget build(BuildContext context) {
    final lines = <String>[];
    final topE = data.topEmotionId;
    if (topE != null) {
      lines.add(
        'Perasaan "${Emotions.byId(topE).label}" paling sering kamu catat dalam '
        '$periodText terakhir (${data.emotionCounts[topE]} kali).',
      );
    }
    final topT = data.topTriggerId;
    if (topT != null) {
      lines.add(
        '"${Triggers.byId(topT).label}" adalah hal yang paling sering kamu pilih '
        '(${data.triggerCounts[topT]} kali).',
      );
    }
    if (data.average != null) {
      lines.add(
        'Rata-rata intensitas perasaanmu ${data.average!.toStringAsFixed(1)} dari 5.',
      );
    }
    final d = data.change;
    if (data.previousTotal > 0) {
      if (d == 0) {
        lines.add('Jumlah check-in sama dengan periode sebelumnya.');
      } else {
        lines.add(
          '${d > 0 ? 'Jumlah check-in naik' : 'Jumlah check-in turun'} ${d.abs()} '
          'dibanding periode sebelumnya.',
        );
      }
    }
    return SoftCard(
      color: AppColors.butter.withAlpha(150),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6, right: 10),
                    child: Icon(
                      Icons.circle,
                      size: 7,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  Expanded(child: Text(l, style: AppText.body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Ringkasan deskriptif aktivitas yang diselesaikan pengguna.
/// Hanya menampilkan data yang dicatat; tidak menyimpulkan efek apa pun.
class _ActivityInsight extends StatelessWidget {
  const _ActivityInsight({required this.days, required this.periodText});
  final int days;
  final String periodText;

  @override
  Widget build(BuildContext context) {
    final acts = context.watch<ActivityViewModel>();
    final mood = context.watch<MoodViewModel>();
    final from = AppDateUtils.startOfDay(DateTime.now())
        .subtract(Duration(days: days - 1));
    final done = acts.completedSince(from);

    if (done.isEmpty) {
      return SoftCard(
        child: Text(
          'Belum ada aktivitas yang diselesaikan dalam $periodText terakhir.',
          style: AppText.bodySoft,
        ),
      );
    }

    final topId = acts.mostFrequentSince(from);
    final top = topId == null ? null : ActivityData.byId(topId);
    final topCount = topId == null ? 0 : acts.countOf(topId, from);

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${done.length}',
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'aktivitas diselesaikan dalam $periodText terakhir',
                  style: AppText.bodySoft,
                ),
              ),
            ],
          ),
          if (top != null) ...[
            const SizedBox(height: 10),
            Text(
              'Paling sering: ${top.title} ($topCount kali)',
              style: AppText.title.copyWith(fontSize: 14),
            ),
          ],
          const SizedBox(height: 14),
          const Text('Riwayat terbaru', style: AppText.caption),
          const SizedBox(height: 6),
          for (final log in done.take(5))
            Builder(
              builder: (context) {
                final a = ActivityData.byId(log.activityId);
                if (a == null) return const SizedBox.shrink();
                final before = log.moodEntryId == null
                    ? null
                    : mood.byId(log.moodEntryId!);
                final beforeText = before?.emotions
                    .map((id) => Emotions.byId(id).label)
                    .join(' & ');
                final afterText = log.afterFeeling == null
                    ? null
                    : Emotions.byId(log.afterFeeling!).label;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: a.color,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: ActivityIllustration(activity: a, size: 40),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a.title,
                              style: AppText.title.copyWith(fontSize: 14),
                            ),
                            Text(
                              AppDateUtils.formatDateTime(
                                log.completedAt ?? log.updatedAt,
                              ),
                              style: AppText.caption,
                            ),
                            if (beforeText != null || afterText != null)
                              Text(
                                [
                                  if (beforeText != null)
                                    'Sebelum: $beforeText',
                                  if (afterText != null)
                                    'Sesudah (catatanmu): $afterText',
                                ].join('  |  '),
                                style: AppText.caption.copyWith(
                                  color: AppColors.ink,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
