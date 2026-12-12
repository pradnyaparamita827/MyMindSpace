import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/constants/emotions.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/date_utils.dart';
import '../../models/mood_entry.dart';
import '../../viewmodels/mood_viewmodel.dart';
import '../../viewmodels/nav_viewmodel.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/mood_tile.dart';
import '../../widgets/segmented_pills.dart';
import '../../widgets/soft_card.dart';

/// Riwayat mood: kalender + daftar. Keduanya memakai sumber data yang sama
/// (MoodViewModel, berdasarkan dateKey) sehingga selalu konsisten.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int _filter = 0; // 0 = Hari, 1 = Minggu, 2 = Bulan
  DateTime _selected = DateTime.now();
  DateTime _focused = DateTime.now();

  (DateTime, DateTime) _range() {
    final s = AppDateUtils.startOfDay(_selected);
    switch (_filter) {
      case 0:
        return (s, s);
      case 1:
        final start = AppDateUtils.startOfWeek(s);
        return (start, DateTime(start.year, start.month, start.day + 6));
      default:
        return (DateTime(s.year, s.month, 1), DateTime(s.year, s.month + 1, 0));
    }
  }

  String _rangeLabel() {
    final (a, b) = _range();
    switch (_filter) {
      case 0:
        return AppDateUtils.formatFull(a);
      case 1:
        return '${AppDateUtils.formatDayMonth(a)} - ${AppDateUtils.formatDayMonth(b)}';
      default:
        return AppDateUtils.formatMonthYear(a);
    }
  }

  void _shift(int dir) {
    setState(() {
      final s = _selected;
      switch (_filter) {
        case 0:
          _selected = DateTime(s.year, s.month, s.day + dir);
        case 1:
          _selected = DateTime(s.year, s.month, s.day + 7 * dir);
        default:
          _selected = DateTime(s.year, s.month + dir, 1);
      }
      _focused = _selected;
    });
  }

  @override
  Widget build(BuildContext context) {
    final mood = context.watch<MoodViewModel>();

    Widget body;
    if (mood.loading) {
      body = const LoadingView();
    } else if (mood.error != null) {
      body = ErrorState(message: mood.error!, onRetry: mood.load);
    } else if (mood.entries.isEmpty) {
      body = EmptyState(
        icon: Icons.calendar_month_rounded,
        title: 'Belum ada riwayat',
        message: 'Riwayat akan muncul di sini setelah kamu melakukan check-in pertama.',
        actionLabel: 'Check-in sekarang',
        onAction: () {
          final nav = context.read<NavViewModel>();
          Navigator.of(context).popUntil((r) => r.isFirst);
          nav.go(1);
        },
      );
    } else {
      final (first, last) = _range();
      final entries = mood.entriesBetweenDays(first, last);
      body = _buildContent(mood, entries);
    }

    return AppScaffold(title: 'Riwayat Mood', body: body);
  }

  Widget _buildContent(MoodViewModel mood, List<MoodEntry> entries) {
    // Kelompokkan per tanggal untuk tampilan mingguan/bulanan.
    final groups = <String, List<MoodEntry>>{};
    for (final e in entries) {
      groups.putIfAbsent(e.dateKey, () => []).add(e);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        SoftCard(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
          child: TableCalendar<MoodEntry>(
            locale: 'id_ID',
            firstDay: DateTime(2020),
            lastDay: DateTime(2100),
            focusedDay: _focused,
            startingDayOfWeek: StartingDayOfWeek.monday,
            availableCalendarFormats: const {CalendarFormat.month: 'Bulan'},
            selectedDayPredicate: (d) => isSameDay(d, _selected),
            eventLoader: (day) => mood.entriesOn(day),
            onDaySelected: (selected, focused) => setState(() {
              _selected = selected;
              _focused = focused;
            }),
            onPageChanged: (focused) => _focused = focused,
            rowHeight: 44,
            daysOfWeekHeight: 24,
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            calendarStyle: const CalendarStyle(
              todayDecoration: BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              todayTextStyle: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
              selectedDecoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              markersMaxCount: 1,
            ),
            calendarBuilders: CalendarBuilders<MoodEntry>(
              markerBuilder: (context, day, events) {
                if (events.isEmpty) return const SizedBox.shrink();
                final color = Emotions.byId(events.first.emotions.first)
                    .faceColor;
                return Positioned(
                  bottom: 4,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Padding(
          padding: EdgeInsets.fromLTRB(6, 6, 6, 0),
          child: Text(
            'Titik di bawah tanggal menandai hari yang ada catatannya.',
            style: AppText.caption,
          ),
        ),
        const SizedBox(height: 16),
        SegmentedPills(
          labels: const ['Harian', 'Mingguan', 'Bulanan'],
          selectedIndex: _filter,
          onChanged: (i) => setState(() => _filter = i),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            IconButton(
              tooltip: 'Sebelumnya',
              onPressed: () => _shift(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                _rangeLabel(),
                textAlign: TextAlign.center,
                style: AppText.title,
              ),
            ),
            IconButton(
              tooltip: 'Berikutnya',
              onPressed: () => _shift(1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          entries.isEmpty
              ? 'Tidak ada catatan'
              : '${entries.length} catatan pada periode ini',
          textAlign: TextAlign.center,
          style: AppText.caption,
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          const SoftCard(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: Text(
                  'Belum ada check-in pada periode ini.',
                  style: AppText.bodySoft,
                ),
              ),
            ),
          )
        else
          for (final key
              in groups.keys.toList()..sort((a, b) => b.compareTo(a))) ...[
            if (_filter != 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 0, 8),
                child: Text(
                  AppDateUtils.relativeDay(groups[key]!.first.createdAt),
                  style: AppText.caption.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            for (final e in groups[key]!)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MoodTile(
                  entry: e,
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.moodDetail,
                    arguments: e.id,
                  ),
                ),
              ),
          ],
      ],
    );
  }
}
