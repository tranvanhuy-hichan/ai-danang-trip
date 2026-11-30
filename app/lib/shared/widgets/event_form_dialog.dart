import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../lang.dart';

enum RecurrenceMode { once, daily, weekly, monthly }

/// Form nhập sự kiện đặc biệt cho địa điểm: hỗ trợ 1 ngày duy nhất, hằng ngày, hằng tuần, hằng tháng + khung giờ.
Future<Map<String, dynamic>?> showEventFormDialog(
  BuildContext context, {
  required List<({String id, String name})> places,
  String? fixedPoiId,
}) async {
  final titleVi = TextEditingController();
  final titleEn = TextEditingController();
  final descVi = TextEditingController();
  var selectedPoiId = fixedPoiId ?? places.firstOrNull?.id;
  var mode = RecurrenceMode.once;
  var category = 'festival';
  var startDate = DateTime.now();
  DateTime? endDate;
  var timeStart = const TimeOfDay(hour: 19, minute: 0);
  var timeEnd = const TimeOfDay(hour: 21, minute: 0);
  final weekdays = <String>{'SA', 'SU'};
  var monthDay = DateTime.now().day;

  const dayChips = [
    ('MO', 'T2'),
    ('TU', 'T3'),
    ('WE', 'T4'),
    ('TH', 'T5'),
    ('FR', 'T6'),
    ('SA', 'T7'),
    ('SU', 'CN'),
  ];

  String fmtTime(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  String? buildRrule() {
    switch (mode) {
      case RecurrenceMode.once:
        return null;
      case RecurrenceMode.daily:
        return 'FREQ=DAILY';
      case RecurrenceMode.weekly:
        final days = weekdays.isEmpty ? ['SA'] : weekdays.toList();
        return 'FREQ=WEEKLY;BYDAY=${days.join(',')}';
      case RecurrenceMode.monthly:
        return 'FREQ=MONTHLY;BYMONTHDAY=$monthDay';
    }
  }

  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setSt) => AlertDialog(
        title: Text(c.t(const LText('Special event', 'Thêm sự kiện đặc biệt'))),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (fixedPoiId == null && places.isNotEmpty) ...[
                DropdownButtonFormField<String?>(
                  initialValue: selectedPoiId,
                  decoration: InputDecoration(labelText: c.t(const LText('Place (optional for Admin)', 'Địa điểm'))),
                  items: [
                    DropdownMenuItem<String?>(value: null, child: Text(c.t(const LText('City-wide / All', 'Toàn thành phố')))),
                    for (final p in places) DropdownMenuItem<String?>(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setSt(() => selectedPoiId = v),
                ),
                const SizedBox(height: 10),
              ],
              TextField(controller: titleVi, decoration: InputDecoration(labelText: c.t(const LText('Event title (VI)', 'Tên sự kiện (VI)')))),
              const SizedBox(height: 8),
              TextField(controller: titleEn, decoration: InputDecoration(labelText: c.t(const LText('Event title (EN)', 'Tên sự kiện (EN)')))),
              const SizedBox(height: 8),
              TextField(controller: descVi, maxLines: 2, decoration: InputDecoration(labelText: c.t(const LText('Description', 'Mô tả ngắn')))),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: InputDecoration(labelText: c.t(const LText('Category', 'Loại sự kiện'))),
                items: [
                  DropdownMenuItem(value: 'festival', child: Text(c.t(const LText('Festival', 'Lễ hội')))),
                  DropdownMenuItem(value: 'show', child: Text(c.t(const LText('Show / Performance', 'Biểu diễn / Show')))),
                  DropdownMenuItem(value: 'market', child: Text(c.t(const LText('Night market / Fair', 'Phiên chợ / Hội chợ')))),
                  DropdownMenuItem(value: 'workshop', child: Text(c.t(const LText('Workshop', 'Workshop / Trải nghiệm')))),
                ],
                onChanged: (v) => setSt(() => category = v ?? 'festival'),
              ),
              const SizedBox(height: 14),
              Text(c.t(const LText('Schedule', 'Tần suất diễn ra')), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final item in [
                  (RecurrenceMode.once, LText('1 day only', '1 ngày duy nhất')),
                  (RecurrenceMode.daily, LText('Daily', 'Hằng ngày')),
                  (RecurrenceMode.weekly, LText('Weekly', 'Hằng tuần')),
                  (RecurrenceMode.monthly, LText('Monthly', 'Hằng tháng')),
                ])
                  ChoiceChip(
                    label: Text(c.t(item.$2)),
                    selected: mode == item.$1,
                    selectedColor: AppColors.accentSoft,
                    onSelected: (_) => setSt(() => mode = item.$1),
                  ),
              ]),
              const SizedBox(height: 10),
              if (mode == RecurrenceMode.weekly) ...[
                Wrap(spacing: 6, children: [
                  for (final d in dayChips)
                    FilterChip(
                      label: Text(d.$2),
                      selected: weekdays.contains(d.$1),
                      onSelected: (on) => setSt(() => on ? weekdays.add(d.$1) : weekdays.remove(d.$1)),
                    ),
                ]),
                const SizedBox(height: 8),
              ],
              if (mode == RecurrenceMode.monthly) ...[
                DropdownButtonFormField<int>(
                  initialValue: monthDay,
                  decoration: InputDecoration(labelText: c.t(const LText('Day of month', 'Ngày trong tháng'))),
                  items: [for (var i = 1; i <= 31; i++) DropdownMenuItem(value: i, child: Text('${c.t(const LText('Day', 'Ngày'))} $i'))],
                  onChanged: (v) => setSt(() => monthDay = v ?? 1),
                ),
                const SizedBox(height: 8),
              ],
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final d = await showDatePicker(context: c, initialDate: startDate, firstDate: DateTime.now().subtract(const Duration(days: 1)), lastDate: DateTime.now().add(const Duration(days: 365)));
                      if (d != null) setSt(() => startDate = d);
                    },
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text('${startDate.day}/${startDate.month}/${startDate.year}'),
                  ),
                ),
                if (mode != RecurrenceMode.once) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final d = await showDatePicker(context: c, initialDate: endDate ?? startDate.add(const Duration(days: 30)), firstDate: startDate, lastDate: DateTime.now().add(const Duration(days: 730)));
                        setSt(() => endDate = d);
                      },
                      child: Text(endDate == null ? c.t(const LText('No end date', 'Không giới hạn')) : '${endDate!.day}/${endDate!.month}/${endDate!.year}'),
                    ),
                  ),
                ],
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final t = await showTimePicker(context: c, initialTime: timeStart);
                      if (t != null) setSt(() => timeStart = t);
                    },
                    icon: const Icon(Icons.schedule, size: 16),
                    label: Text('${c.t(const LText('From', 'Từ'))} ${fmtTime(timeStart)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final t = await showTimePicker(context: c, initialTime: timeEnd);
                      if (t != null) setSt(() => timeEnd = t);
                    },
                    icon: const Icon(Icons.schedule, size: 16),
                    label: Text('${c.t(const LText('To', 'Đến'))} ${fmtTime(timeEnd)}'),
                  ),
                ),
              ]),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
          FilledButton(
            onPressed: () {
              if (titleVi.text.trim().length >= 2) Navigator.pop(c, true);
            },
            child: Text(c.t(const LText('Save event', 'Lưu sự kiện'))),
          ),
        ],
      ),
    ),
  );
  if (ok != true) return null;

  final startDt = DateTime(startDate.year, startDate.month, startDate.day, timeStart.hour, timeStart.minute).toUtc();
  final endDt = endDate == null ? null : DateTime(endDate!.year, endDate!.month, endDate!.day, 23, 59).toUtc();
  final rrule = buildRrule();
  return {
    if (selectedPoiId != null) 'poi_id': selectedPoiId,
    'title_vi': titleVi.text.trim(),
    'title_en': titleEn.text.trim().isEmpty ? titleVi.text.trim() : titleEn.text.trim(),
    'description_vi': descVi.text.trim(),
    'category': category,
    'start_at': startDt.toIso8601String(),
    if (endDt != null) 'end_at': endDt.toIso8601String(),
    if (rrule != null) 'rrule': rrule,
    'time_of_day_start': fmtTime(timeStart),
    'time_of_day_end': fmtTime(timeEnd),
  };
}
