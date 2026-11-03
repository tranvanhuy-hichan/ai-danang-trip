import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories.dart';
import '../../data/trip_engine.dart';
import '../../shared/lang.dart';
import '../../data/pois.dart';
import '../../shared/models/poi.dart';
import '../../shared/widgets/app_button.dart';

/// Chọn chuyến đi + ngày để thêm một địa điểm. AI gợi ý khung giờ và cảnh báo nếu vượt giờ đóng cửa.
Future<void> showAddToTripSheet(BuildContext context, Poi poi) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
    builder: (_) => _AddToTripSheet(poi: poi),
  );
}

class _AddToTripSheet extends ConsumerStatefulWidget {
  const _AddToTripSheet({required this.poi});
  final Poi poi;

  @override
  ConsumerState<_AddToTripSheet> createState() => _AddToTripSheetState();
}

class _AddToTripSheetState extends ConsumerState<_AddToTripSheet> {
  String? _tripId;
  int _day = 0;

  @override
  Widget build(BuildContext context) {
    final trips = ref.watch(tripsProvider);
    final lang = context.lang;
    final locale = Localizations.localeOf(context).toString();

    if (trips.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.luggage_outlined, size: 48, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(context.t(const LText('You have no trips yet', 'Bạn chưa có chuyến đi nào')), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(context.t(const LText('Create a trip and the AI will plan it around this place.', 'Tạo chuyến đi và AI sẽ lập lịch xoay quanh địa điểm này.')),
              textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, height: 1.4)),
          const SizedBox(height: 20),
          PrimaryButton(
            icon: Icons.add_location_alt_rounded,
            label: context.t(const LText('Create a trip', 'Tạo chuyến đi')),
            onPressed: () {
              Navigator.of(context).pop();
              context.push('/trip/new');
            },
          ),
        ]),
      );
    }

    final trip = trips.firstWhere((t) => t.id == _tripId, orElse: () => trips.first);
    _tripId ??= trip.id;
    final day = trip.days[_day.clamp(0, trip.days.length - 1)];
    final already = trip.days.any((d) => d.items.any((i) => i.poiId == widget.poi.id));
    // Dự đoán giờ nếu thêm vào cuối ngày
    final startGuess = day.items.isEmpty ? 9 * 60 : day.items.last.endMin + (day.items.isEmpty ? 0 : travelMinutesBetween(poiById(day.items.last.poiId), widget.poi));
    final endGuess = startGuess + widget.poi.durationMin;
    final close = widget.poi.closeMinutes;
    final tooLate = close != null && endGuess > close;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(context.t(const LText('Add to trip', 'Thêm vào chuyến đi')), style: Theme.of(context).textTheme.titleLarge),
          Text(widget.poi.nameFor(lang), style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 16),
          for (final t in trips)
            GestureDetector(
              onTap: () => setState(() {
                _tripId = t.id;
                _day = 0;
              }),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: t.id == _tripId ? AppColors.accentSoft : Colors.white,
                  border: Border.all(color: t.id == _tripId ? AppColors.accent : AppColors.line, width: t.id == _tripId ? 1.6 : 1),
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                ),
                child: Row(children: [
                  Icon(t.id == _tripId ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: t.id == _tripId ? AppColors.accent : AppColors.muted),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${DateFormat.MMMd(locale).format(t.days.first.date)} – ${DateFormat.MMMd(locale).format(t.days.last.date)}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    ]),
                  ),
                ]),
              ),
            ),
          const SizedBox(height: 8),
          Text(context.t(const LText('Which day?', 'Ngày nào?')), style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: trip.days.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final on = i == _day;
                return GestureDetector(
                  onTap: () => setState(() => _day = i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: on ? AppColors.accent : Colors.white, border: Border.all(color: on ? AppColors.accent : AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
                    child: Text('${context.t(const LText('Day', 'Ngày'))} ${i + 1} · ${DateFormat.E(locale).format(trip.days[i].date)}', style: TextStyle(fontWeight: FontWeight.w600, color: on ? Colors.white : AppColors.ink)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: tooLate ? AppColors.sunSoft : AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.medium)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(tooLate ? Icons.warning_amber_rounded : Icons.auto_awesome_rounded, size: 18, color: tooLate ? AppColors.sun : AppColors.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tooLate
                      ? context.t(LText('Heads up: it would run until ${fmtTime(endGuess)}, after closing time (${fmtTime(close)}). You can reorder it earlier after adding.',
                          'Lưu ý: sẽ kéo dài đến ${fmtTime(endGuess)}, sau giờ đóng cửa (${fmtTime(close)}). Bạn có thể kéo lên sớm hơn sau khi thêm.'))
                      : context.t(LText('AI suggests ${fmtTime(startGuess)}–${fmtTime(endGuess)} at the end of Day ${_day + 1}${already ? ' · already in this trip on another day' : ''}.',
                          'AI gợi ý ${fmtTime(startGuess)}–${fmtTime(endGuess)} ở cuối Ngày ${_day + 1}${already ? ' · địa điểm này đã có trong chuyến đi ở ngày khác' : ''}.')),
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            icon: Icons.check_rounded,
            label: context.t(const LText('Add to this day', 'Thêm vào ngày này')),
            onPressed: () {
              ref.read(tripsProvider.notifier).addPoi(trip.id, _day, widget.poi.id);
              final messenger = ScaffoldMessenger.of(context);
              final router = GoRouter.of(context);
              Navigator.of(context).pop();
              messenger.showSnackBar(SnackBar(
                content: Text(context.t(LText('Added to Day ${_day + 1}', 'Đã thêm vào Ngày ${_day + 1}'))),
                action: SnackBarAction(label: context.t(const LText('View', 'Xem')), textColor: Colors.white, onPressed: () => router.push('/trip/${trip.id}')),
              ));
            },
          ),
        ]),
      ),
    );
  }
}
