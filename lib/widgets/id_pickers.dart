import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../core/utils/date_utils.dart';

/// Pemilih tanggal berbahasa Indonesia.
///
/// Dibuat dengan TableCalendar (locale id_ID) agar nama bulan dan hari selalu
/// Indonesia tanpa bergantung pada paket lokalisasi bawaan Flutter.
/// Mengembalikan null jika dibatalkan.
Future<DateTime?> showIdDatePicker(
  BuildContext context, {
  DateTime? initialDate,
  String title = 'Pilih tanggal',
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => _IdDateDialog(initialDate: initialDate, title: title),
  );
}

class _IdDateDialog extends StatefulWidget {
  const _IdDateDialog({required this.initialDate, required this.title});
  final DateTime? initialDate;
  final String title;

  @override
  State<_IdDateDialog> createState() => _IdDateDialogState();
}

class _IdDateDialogState extends State<_IdDateDialog> {
  late DateTime _focused;
  DateTime? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialDate;
    _focused = widget.initialDate ?? DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      contentPadding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: TableCalendar<Object>(
            locale: 'id_ID',
            firstDay: DateTime(2020),
            lastDay: DateTime(2100),
            focusedDay: _focused,
            startingDayOfWeek: StartingDayOfWeek.monday,
            availableCalendarFormats: const {CalendarFormat.month: 'Bulan'},
            selectedDayPredicate: (d) =>
                _selected != null && isSameDay(d, _selected),
            onDaySelected: (selected, focused) => setState(() {
              _selected = selected;
              _focused = focused;
            }),
            onPageChanged: (focused) => _focused = focused,
            rowHeight: 42,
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
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _selected == null
              ? null
              : () =>
                    Navigator.pop(context, AppDateUtils.startOfDay(_selected!)),
          child: const Text('Pilih'),
        ),
      ],
    );
  }
}

/// Pemilih jam (format 24 jam) berbahasa Indonesia.
/// Mengembalikan null jika dibatalkan.
Future<TimeOfDay?> showIdTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
  String title = 'Pilih waktu',
}) {
  return showDialog<TimeOfDay>(
    context: context,
    builder: (_) => _IdTimeDialog(initialTime: initialTime, title: title),
  );
}

class _IdTimeDialog extends StatefulWidget {
  const _IdTimeDialog({required this.initialTime, required this.title});
  final TimeOfDay initialTime;
  final String title;

  @override
  State<_IdTimeDialog> createState() => _IdTimeDialogState();
}

class _IdTimeDialogState extends State<_IdTimeDialog> {
  late int _hour;
  late int _minute;

  @override
  void initState() {
    super.initState();
    _hour = widget.initialTime.hour;
    _minute = widget.initialTime.minute;
  }

  String _two(int v) => v.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _Field(
            label: 'Jam',
            value: _hour,
            count: 24,
            format: _two,
            onChanged: (v) => setState(() => _hour = v),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 22, 12, 0),
            child: Text(':', style: AppText.h1),
          ),
          _Field(
            label: 'Menit',
            value: _minute,
            count: 60,
            format: _two,
            onChanged: (v) => setState(() => _minute = v),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () =>
              Navigator.pop(context, TimeOfDay(hour: _hour, minute: _minute)),
          child: const Text('Pilih'),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    required this.count,
    required this.format,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int count;
  final String Function(int) format;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppText.caption),
        const SizedBox(height: 4),
        DropdownButton<int>(
          value: value,
          menuMaxHeight: 280,
          underline: const SizedBox.shrink(),
          style: AppText.h2.copyWith(fontSize: 22),
          items: [
            for (var i = 0; i < count; i++)
              DropdownMenuItem<int>(value: i, child: Text(format(i))),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ],
    );
  }
}
