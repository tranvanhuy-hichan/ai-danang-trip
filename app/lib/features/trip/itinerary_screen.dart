import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../data/poi_utils.dart';
import '../../data/pois.dart';
import '../../data/repositories.dart';
import '../../data/trip_engine.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/format.dart';
import '../../shared/lang.dart';
import '../../shared/models/itinerary.dart';
import '../../shared/models/poi.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/photo.dart';
import '../../shared/widgets/poi_card.dart';
import '../../shared/widgets/reveal.dart';

/// Lịch trình (F02/F03/F07): xem theo ngày, sửa tay (kéo thả/ghim/xoá), nhờ AI thay, thích ứng thời tiết & sự kiện.
class ItineraryScreen extends ConsumerStatefulWidget {
  const ItineraryScreen({super.key, required this.tripId, this.initialDay = 0});
  final String tripId;
  final int initialDay;

  @override
  ConsumerState<ItineraryScreen> createState() => _ItineraryScreenState();
}

class _ItineraryScreenState extends ConsumerState<ItineraryScreen> {
  late int _day = widget.initialDay;
  bool _edit = false;

  void _undoSnack(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(message),
      action: SnackBarAction(label: context.t(const LText('Undo', 'Hoàn tác')), textColor: Colors.white, onPressed: () => ref.read(tripsProvider.notifier).undo(widget.tripId)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final trip = ref.watch(tripProvider(widget.tripId));
    if (trip == null) return Scaffold(appBar: AppBar(), body: Center(child: Text(l10n.errorGeneric)));
    final day = trip.days[_day.clamp(0, trip.days.length - 1)];
    final dayIndex = trip.days.indexOf(day);
    final notifier = ref.read(tripsProvider.notifier);
    final locale = Localizations.localeOf(context).toString();
    final lang = context.lang;
    final cover = poiById(trip.days.first.items.first.poiId);
    final over = trip.totalCostEst > trip.budget;

    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 220,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          foregroundColor: AppColors.ink,
          leadingWidth: 64,
          leading: Padding(padding: const EdgeInsets.only(left: 12, top: 4, bottom: 4), child: PhotoIconButton(icon: Icons.arrow_back_rounded, onPressed: () => context.pop())),
          actions: [
            if (notifier.canUndo(trip.id)) Padding(padding: const EdgeInsets.only(right: 8, top: 4, bottom: 4), child: PhotoIconButton(icon: Icons.undo_rounded, tooltip: context.t(const LText('Undo', 'Hoàn tác')), onPressed: () => notifier.undo(trip.id))),
            Padding(padding: const EdgeInsets.only(right: 8, top: 4, bottom: 4), child: PhotoIconButton(icon: Icons.group_outlined, tooltip: context.t(const LText('Group members', 'Thành viên nhóm')), onPressed: () => _showMembersSheet(context, ref, trip.id))),
            Padding(padding: const EdgeInsets.only(right: 8, top: 4, bottom: 4), child: PhotoIconButton(icon: Icons.map_rounded, tooltip: context.t(const LText('Map', 'Bản đồ')), onPressed: () => context.push('/trip/${trip.id}/map?day=$dayIndex'))),
            Padding(
              padding: const EdgeInsets.only(right: 12, top: 4, bottom: 4),
              child: PopupMenuButton<String>(
                tooltip: '',
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.medium)),
                icon: Container(width: 40, height: 40, decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.35), shape: BoxShape.circle), child: const Icon(Icons.more_horiz_rounded, color: Colors.white, size: 21)),
                onSelected: (v) {
                  switch (v) {
                    case 'rain':
                      final changed = notifier.simulateRain(trip.id, dayIndex);
                      if (!changed) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Rain forecast, but nothing outdoors needs changing on this day', 'Dự báo mưa nhưng ngày này không có điểm ngoài trời cần đổi')))));
                    case 'clear':
                      notifier.clearRain(trip.id, dayIndex);
                    case 'budget':
                      context.push('/trip/${trip.id}/budget');
                    case 'delete':
                      notifier.remove(trip.id);
                      context.pop();
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'budget', child: ListTile(dense: true, leading: const Icon(Icons.account_balance_wallet_outlined), title: Text(context.t(const LText('Budget', 'Ngân sách'))))),
                  PopupMenuItem(value: day.rainy ? 'clear' : 'rain', child: ListTile(dense: true, leading: Icon(day.rainy ? Icons.wb_sunny_outlined : Icons.umbrella_outlined), title: Text(day.rainy ? context.t(const LText('Demo: clear the rain', 'Demo: xoá giả lập mưa')) : context.t(const LText('Demo: simulate heavy rain', 'Demo: giả lập mưa lớn'))))),
                  PopupMenuItem(value: 'delete', child: ListTile(dense: true, leading: const Icon(Icons.delete_outline_rounded, color: AppColors.danger), title: Text(context.t(const LText('Delete trip', 'Xoá chuyến đi')), style: const TextStyle(color: AppColors.danger)))),
                ],
              ),
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            titlePadding: const EdgeInsetsDirectional.only(start: 64, bottom: 14, end: 140),
            title: Text(trip.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700, fontSize: 17)),
            background: Stack(fit: StackFit.expand, children: [
              Photo(cover.image, radius: 0),
              const DecoratedBox(decoration: photoScrimTop),
              const DecoratedBox(decoration: photoScrimBottom),
              Positioned(
                left: 20,
                right: 20,
                bottom: 20,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(trip.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 26)),
                  Text('${DateFormat.MMMd(locale).format(trip.days.first.date)} – ${DateFormat.MMMd(locale).format(trip.days.last.date)} · ${trip.adults + trip.children} ${context.t(const LText('travellers', 'người'))}', style: const TextStyle(color: Colors.white, fontSize: 14)),
                ]),
              ),
            ]),
          ),
        ),

        // ---- Đề xuất của agent ----
        for (final p in trip.pendingProposals)
          SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 0), child: Reveal(child: _ProposalCard(trip: trip, proposal: p, onResolved: (accepted) {
            notifier.resolveProposal(trip.id, p.id, accept: accepted);
            if (accepted) {
              setState(() => _day = p.dayIndex);
              _undoSnack(context.t(const LText('Itinerary updated', 'Đã cập nhật lịch trình')));
            }
          })))),

        // ---- Ngân sách ----
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.medium),
              onTap: () => context.push('/trip/${trip.id}/budget'),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(border: Border.all(color: over ? AppColors.danger.withValues(alpha: 0.5) : AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(over ? Icons.warning_amber_rounded : Icons.account_balance_wallet_outlined, size: 18, color: over ? AppColors.danger : AppColors.accent),
                    const SizedBox(width: 8),
                    Flexible(flex: 0, child: Text(l10n.estimatedCost, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 13.5))),
                    const Spacer(),
                    Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text('${formatVnd(trip.totalCostEst)} / ${formatVnd(trip.budget)}', style: TextStyle(fontWeight: FontWeight.w700, color: over ? AppColors.danger : AppColors.ink)))),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                  ]),
                  const SizedBox(height: 10),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: trip.budget == 0 ? 0 : (trip.totalCostEst / trip.budget).clamp(0, 1).toDouble()),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: v, minHeight: 6, backgroundColor: AppColors.line, color: over ? AppColors.danger : AppColors.accent)),
                  ),
                ]),
              ),
            ),
          ),
        ),

        // ---- Chọn ngày ----
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 16),
            child: SizedBox(
              height: 74,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: trip.days.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final d = trip.days[i];
                  final w = weatherFor(d);
                  final on = i == dayIndex;
                  final hasProposal = trip.pendingProposals.any((p) => p.dayIndex == i);
                  return GestureDetector(
                    onTap: () => setState(() {
                      _day = i;
                      _edit = false;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 82,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(color: on ? AppColors.accent : Colors.white, border: Border.all(color: on ? AppColors.accent : AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
                      child: Stack(children: [
                        Center(
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Text(l10n.dayN(i + 1), style: TextStyle(fontWeight: FontWeight.w700, color: on ? Colors.white : AppColors.ink)),
                            Text(DateFormat.MMMd(locale).format(d.date), style: TextStyle(fontSize: 12, color: on ? Colors.white70 : AppColors.muted)),
                            const SizedBox(height: 2),
                            Row(mainAxisSize: MainAxisSize.min, children: [Icon(weatherIcon(w), size: 14, color: on ? Colors.white : weatherColor(w)), const SizedBox(width: 3), Text('${w.tempC}°', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: on ? Colors.white : AppColors.ink))]),
                          ]),
                        ),
                        if (hasProposal) Positioned(top: 2, right: 6, child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.danger, shape: BoxShape.circle))),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ),
        ),

        // ---- Đầu ngày: ngày, thời tiết, sự kiện, nút sửa ----
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(DateFormat.MMMEd(locale).format(day.date), style: Theme.of(context).textTheme.titleLarge)),
                TextButton.icon(
                  onPressed: () => setState(() => _edit = !_edit),
                  icon: Icon(_edit ? Icons.check_rounded : Icons.edit_outlined, size: 18),
                  label: Text(_edit ? context.t(const LText('Done', 'Xong')) : context.t(const LText('Edit', 'Sửa'))),
                ),
              ]),
              const SizedBox(height: 4),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _Chip(icon: weatherIcon(weatherFor(day)), color: weatherColor(weatherFor(day)), text: '${lang == 'vi' ? weatherFor(day).summaryVi : weatherFor(day).summary} · ${weatherFor(day).tempC}° · ${context.t(const LText('rain', 'mưa'))} ${weatherFor(day).rainChance}%'),
                for (final i in day.items)
                  if (eventFor(poiById(i.poiId), day.date) != null) _Chip(icon: Icons.local_fire_department_rounded, color: AppColors.sun, text: context.t(eventFor(poiById(i.poiId), day.date)!)),
              ]),
              if (_edit)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(context.t(const LText('Drag ≡ to reorder · 🔒 keeps a stop fixed · ✨ asks AI for an alternative', 'Kéo ≡ để đổi thứ tự · 🔒 ghim điểm · ✨ nhờ AI gợi ý thay thế')), style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                ),
            ]),
          ),
        ),

        // ---- Danh sách điểm ----
        if (_edit)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            sliver: SliverReorderableList(
              itemCount: day.items.length,
              onReorderItem: (o, n) => notifier.reorder(trip.id, dayIndex, o, n),
              proxyDecorator: (child, _, anim) => Material(elevation: 6, color: Colors.transparent, shadowColor: Colors.black26, child: child),
              itemBuilder: (_, i) => _EditRow(
                key: ValueKey(day.items[i].id),
                index: i,
                item: day.items[i],
                onLock: () => notifier.toggleLock(trip.id, dayIndex, day.items[i].id),
                onAi: () => _showAskAi(trip, dayIndex, day.items[i]),
                onDelete: () {
                  notifier.removeItem(trip.id, dayIndex, day.items[i].id);
                  _undoSnack(context.t(const LText('Stop removed', 'Đã xoá điểm')));
                },
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            sliver: SliverList(delegate: SliverChildBuilderDelegate((_, i) => Reveal(index: i, child: _TimelineItem(item: day.items[i], date: day.date, last: i == day.items.length - 1)), childCount: day.items.length)),
          ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            child: Column(children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.accent), foregroundColor: AppColors.accent),
                onPressed: () => _showAddPlace(trip, dayIndex),
                icon: const Icon(Icons.add_rounded),
                label: Text(context.t(const LText('Add a place to this day', 'Thêm địa điểm vào ngày này'))),
              ),
              const SizedBox(height: 14),
              Text(l10n.aiGeneratedNote, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ]),
          ),
        ),
      ]),
    );
  }

  // ---------------------------------------------------------------------------
  void _showAddPlace(Itinerary trip, int dayIndex) {
    final inDay = trip.days[dayIndex].items.map((i) => i.poiId).toSet();
    final choices = [...allPois, ...extraPois].where((p) => !inDay.contains(p.id) && (!trip.stroller || p.accessScore >= minAccessWithStroller)).toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
      builder: (sheet) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (_, scroll) => ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
          Text(context.t(const LText('Add a place', 'Thêm địa điểm')), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          for (final p in choices)
            InkWell(
              onTap: () {
                Navigator.of(sheet).pop();
                ref.read(tripsProvider.notifier).addPoi(trip.id, dayIndex, p.id);
                _undoSnack(context.t(LText('Added ${p.name}', 'Đã thêm ${p.nameVi}')));
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(children: [
                  SizedBox(width: 64, height: 64, child: Photo(p.image)),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.nameFor(context.lang), style: const TextStyle(fontWeight: FontWeight.w700)), Text(p.area, style: const TextStyle(color: AppColors.muted, fontSize: 13)), RatingText(p.rating)])),
                  const Icon(Icons.add_circle_outline_rounded, color: AppColors.accent),
                ]),
              ),
            ),
        ]),
      ),
    );
  }

  void _showAskAi(Itinerary trip, int dayIndex, ItineraryItem item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
      builder: (sheet) => _AskAiSheet(
        tripId: trip.id,
        dayIndex: dayIndex,
        item: item,
        onAccept: (poi) {
          Navigator.of(sheet).pop();
          ref.read(tripsProvider.notifier).replaceItem(trip.id, item.id, poi.id);
          _undoSnack(context.t(LText('Replaced with ${poi.name}', 'Đã thay bằng ${poi.nameVi}')));
        },
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(AppRadius.small)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 15, color: color), const SizedBox(width: 6), Flexible(child: Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: color == AppColors.muted ? AppColors.ink : color)))]),
      );
}

String warningText(BuildContext context, Warning w, Poi p) => switch (w) {
      Warning.closedAfter => context.t(LText('Closes at ${fmtTime(p.closeMinutes!)}', 'Đóng cửa lúc ${fmtTime(p.closeMinutes!)}')),
      Warning.closedBefore => context.t(LText('Opens at ${fmtTime(p.openMinutes!)}', 'Mở cửa lúc ${fmtTime(p.openMinutes!)}')),
      Warning.overlapsFixed => context.t(const LText('Starts after the event time', 'Bắt đầu sau giờ sự kiện')),
    };

// =============================================================================
// Thẻ đề xuất của agent
// =============================================================================
class _ProposalCard extends StatelessWidget {
  const _ProposalCard({required this.trip, required this.proposal, required this.onResolved});
  final Itinerary trip;
  final Proposal proposal;
  final ValueChanged<bool> onResolved;

  @override
  Widget build(BuildContext context) {
    final weather = proposal.trigger == 'weather';
    final color = weather ? AppColors.accent : AppColors.sun;
    final lang = context.lang;
    final day = trip.days[proposal.dayIndex];
    return Container(
      decoration: BoxDecoration(color: color.withValues(alpha: 0.06), border: Border.all(color: color.withValues(alpha: 0.4)), borderRadius: BorderRadius.circular(AppRadius.medium)),
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(weather ? Icons.umbrella_rounded : Icons.local_fire_department_rounded, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(proposal.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5))),
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)), child: const Text('AI', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 6),
        Text(proposal.reason, style: const TextStyle(fontSize: 13.5, height: 1.4)),
        const SizedBox(height: 10),
        for (final c in proposal.changes)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              if (c.itemId != null) ...[
                Flexible(child: Text(poiById(day.items.firstWhere((i) => i.id == c.itemId, orElse: () => day.items.first).poiId).nameFor(lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(decoration: TextDecoration.lineThrough, color: AppColors.muted, fontSize: 13))),
                const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.muted)),
              ] else
                const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.add_circle_outline_rounded, size: 15, color: AppColors.sun)),
              Flexible(child: Text(poiById(c.toPoiId).nameFor(lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
            ]),
          ),
        Text('${context.t(const LText('Source', 'Nguồn'))}: ${proposal.source}', style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)), onPressed: () => onResolved(false), child: Text(context.t(const LText('Keep my plan', 'Giữ nguyên'))))),
          const SizedBox(width: 10),
          Expanded(child: PrimaryButton(small: true, label: context.t(const LText('Apply changes', 'Áp dụng')), onPressed: () => onResolved(true))),
        ]),
      ]),
    );
  }
}

// =============================================================================
// Mục trong chế độ xem (timeline) và chế độ sửa
// =============================================================================
class _TimelineItem extends StatelessWidget {
  const _TimelineItem({required this.item, required this.date, required this.last});
  final ItineraryItem item;
  final DateTime date;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final poi = poiById(item.poiId);
    final warns = warningsFor(item);
    final tag = 'trip-${item.id}';

    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 50,
          child: Column(children: [
            Text(fmtTime(item.startMin), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
            const SizedBox(height: 6),
            Container(width: 10, height: 10, decoration: BoxDecoration(color: item.isLocked ? AppColors.accent : Colors.white, shape: BoxShape.circle, border: Border.all(color: AppColors.accent, width: 2.5))),
            Expanded(child: Container(width: 1.5, color: last ? Colors.transparent : AppColors.line)),
          ]),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (item.travelMinutes != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    const Icon(Icons.directions_car_outlined, size: 15, color: AppColors.muted),
                    const SizedBox(width: 6),
                    Text('${item.travelMinutes} min', style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                  ]),
                ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => openPoi(context, poi, tag),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Hero(tag: tag, child: SizedBox(width: 84, height: 84, child: Photo(poi.image))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(poi.nameFor(context.lang), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, height: 1.25))),
                        if (item.isLocked) const Icon(Icons.lock_rounded, size: 15, color: AppColors.accent),
                      ]),
                      const SizedBox(height: 3),
                      Text('${fmtTime(item.startMin)} – ${fmtTime(item.endMin)}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                      const SizedBox(height: 3),
                      Text(item.costMax == 0 ? context.t(const LText('Free', 'Miễn phí')) : formatRange(item.costMin, item.costMax), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    ]),
                  ),
                ]),
              ),
              if (item.booked || warns.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  if (item.booked) _Chip(icon: Icons.confirmation_number_rounded, color: AppColors.teal, text: context.t(const LText('Ticket booked', 'Đã đặt vé'))),
                  for (final w in warns) _Chip(icon: Icons.warning_amber_rounded, color: AppColors.sun, text: warningText(context, w, poi)),
                ]),
              ],
              if (item.reason != null) ...[
                const SizedBox(height: 10),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(padding: EdgeInsets.only(top: 1), child: Icon(Icons.auto_awesome_outlined, size: 15, color: AppColors.accent)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: '${l10n.whyThisPlace}: ', style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.accentDeep)),
                        TextSpan(text: context.t(item.reason!)),
                      ]),
                      style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4),
                    ),
                  ),
                ]),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}

class _EditRow extends StatelessWidget {
  const _EditRow({super.key, required this.index, required this.item, required this.onLock, required this.onAi, required this.onDelete});
  final int index;
  final ItineraryItem item;
  final VoidCallback onLock;
  final VoidCallback onAi;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final poi = poiById(item.poiId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: item.isLocked ? AppColors.accent : AppColors.line, width: item.isLocked ? 1.6 : 1), borderRadius: BorderRadius.circular(AppRadius.medium)),
        child: Row(children: [
          ReorderableDragStartListener(index: index, child: const Padding(padding: EdgeInsets.symmetric(horizontal: 10, vertical: 14), child: Icon(Icons.drag_indicator_rounded, color: AppColors.muted))),
          SizedBox(width: 56, height: 56, child: Photo(poi.image)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(poi.nameFor(context.lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
              Text('${fmtTime(item.startMin)} – ${fmtTime(item.endMin)}', style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ]),
          ),
          IconButton(visualDensity: VisualDensity.compact, tooltip: context.t(const LText('Lock', 'Ghim')), onPressed: onLock, icon: Icon(item.isLocked ? Icons.lock_rounded : Icons.lock_open_rounded, size: 20, color: item.isLocked ? AppColors.accent : AppColors.muted)),
          IconButton(visualDensity: VisualDensity.compact, tooltip: context.t(const LText('Ask AI', 'Nhờ AI')), onPressed: item.isLocked ? null : onAi, icon: Icon(Icons.auto_awesome_rounded, size: 20, color: item.isLocked ? AppColors.line : AppColors.accent)),
          IconButton(visualDensity: VisualDensity.compact, tooltip: context.t(const LText('Remove', 'Xoá')), onPressed: item.isLocked ? null : onDelete, icon: Icon(Icons.delete_outline_rounded, size: 20, color: item.isLocked ? AppColors.line : AppColors.danger)),
        ]),
      ),
    );
  }
}

Future<void> _showMembersSheet(BuildContext context, WidgetRef ref, String tripId) async {
  final dio = ref.read(dioProvider);
  var members = <Map<String, dynamic>>[];
  try {
    members = ((await dio.get<List<dynamic>>('/trips/$tripId/members')).data ?? []).cast<Map<String, dynamic>>();
  } catch (_) {}
  if (!context.mounted) return;
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => StatefulBuilder(
      builder: (c, setSt) => Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + MediaQuery.viewInsetsOf(c).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.t(const LText('Group members', 'Thành viên chuyến đi')), style: Theme.of(c).textTheme.titleLarge),
          const SizedBox(height: 10),
          for (final m in members)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(backgroundColor: AppColors.accentSoft, child: Text('${m['name']}'.characters.first.toUpperCase(), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700))),
              title: Text('${m['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${m['email'] ?? m['role']}'),
              trailing: m['role'] == 'owner'
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, color: AppColors.danger),
                      onPressed: () async {
                        await dio.delete<void>('/trips/$tripId/members/${m['id']}');
                        members = ((await dio.get<List<dynamic>>('/trips/$tripId/members')).data ?? []).cast<Map<String, dynamic>>();
                        setSt(() {});
                      },
                    ),
            ),
          const Divider(),
          TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: c.t(const LText('Invite by email (optional)', 'Mời theo email (tuỳ chọn)')))),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: nameCtrl, decoration: InputDecoration(labelText: c.t(const LText('Member name', 'Tên thành viên'))))),
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 50)),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty && emailCtrl.text.trim().isEmpty) return;
                await dio.post<void>('/trips/$tripId/members', data: {
                  if (nameCtrl.text.trim().isNotEmpty) 'name': nameCtrl.text.trim(),
                  if (emailCtrl.text.trim().isNotEmpty) 'email': emailCtrl.text.trim(),
                });
                nameCtrl.clear();
                emailCtrl.clear();
                members = ((await dio.get<List<dynamic>>('/trips/$tripId/members')).data ?? []).cast<Map<String, dynamic>>();
                setSt(() {});
              },
              child: Text(c.t(const LText('Add', 'Thêm'))),
            ),
          ]),
        ]),
      ),
    ),
  );
}

// =============================================================================
// "Nhờ AI sửa": nhập lệnh tự nhiên → 2–3 phương án thay thế kèm chênh lệch
// =============================================================================
class _AskAiSheet extends ConsumerStatefulWidget {
  const _AskAiSheet({required this.tripId, required this.dayIndex, required this.item, required this.onAccept});
  final String tripId;
  final int dayIndex;
  final ItineraryItem item;
  final ValueChanged<Poi> onAccept;

  @override
  ConsumerState<_AskAiSheet> createState() => _AskAiSheetState();
}

class _AskAiSheetState extends ConsumerState<_AskAiSheet> {
  final _text = TextEditingController();
  AiIntent? _intent;
  List<Alternative>? _results;
  bool _thinking = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _run(AiIntent intent) async {
    final trip = ref.read(tripProvider(widget.tripId));
    if (trip == null) return;
    setState(() {
      _intent = intent;
      _thinking = true;
      _results = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 700)); // agent "suy nghĩ"
    if (!mounted) return;
    setState(() {
      _thinking = false;
      _results = alternativesFor(trip, widget.dayIndex, widget.item.id, intent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final poi = poiById(widget.item.poiId);
    final lang = context.lang;
    final chips = <(AiIntent, LText)>[
      (AiIntent.cheaper, const LText('Cheaper', 'Rẻ hơn')),
      (AiIntent.indoor, const LText('Indoor', 'Trong nhà')),
      (AiIntent.lessWalking, const LText('Less walking', 'Ít đi bộ')),
      (AiIntent.similar, const LText('Something similar', 'Tương tự')),
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            const Icon(Icons.auto_awesome_rounded, color: AppColors.accent),
            const SizedBox(width: 8),
            Expanded(child: Text(context.t(const LText('Ask AI to change this stop', 'Nhờ AI đổi điểm này')), style: Theme.of(context).textTheme.titleLarge)),
          ]),
          const SizedBox(height: 4),
          Text('${context.t(const LText('Replacing', 'Đang thay'))}: ${poi.nameFor(lang)}', style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 14),
          TextField(
            controller: _text,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: context.t(const LText('e.g. "a cheaper place" or "something indoors"', 'vd. "chỗ nào rẻ hơn" hoặc "chỗ trong nhà"')),
              suffixIcon: IconButton(icon: const Icon(Icons.arrow_upward_rounded, color: AppColors.accent), onPressed: () => _run(parseIntent(_text.text))),
            ),
            onSubmitted: (v) => _run(parseIntent(v)),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final c in chips) ActionChip(label: Text(context.t(c.$2)), onPressed: () => _run(c.$1))]),
          const SizedBox(height: 14),
          if (_thinking)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Row(children: [const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4)), const SizedBox(width: 12), Text(context.t(const LText('Looking for places that fit your day…', 'Đang tìm địa điểm hợp với ngày của bạn…')), style: const TextStyle(color: AppColors.muted))]),
            ),
          if (_results != null && _results!.isEmpty)
            Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Text(context.t(const LText('I couldn\'t find a better fit for that. Try a different request.', 'Tôi chưa tìm được lựa chọn nào phù hợp hơn. Hãy thử yêu cầu khác.')), style: const TextStyle(color: AppColors.muted))),
          if (_results != null)
            for (final a in _results!)
              Reveal(
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
                  child: Row(children: [
                    SizedBox(width: 64, height: 64, child: Photo(a.poi.image)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(a.poi.nameFor(lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                          Text(a.costDelta == 0 ? context.t(const LText('Same cost', 'Cùng chi phí')) : '${a.costDelta < 0 ? '−' : '+'}${formatVnd(a.costDelta.abs())}', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: a.costDelta < 0 ? AppColors.teal : (a.costDelta > 0 ? AppColors.sun : AppColors.muted))),
                          if (a.travelDelta != 0) Text('  ·  ${a.travelDelta > 0 ? '+' : '−'}${a.travelDelta.abs()} min', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                          Text('  ·  ★ ${a.poi.rating}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                        ]),
                        if (!a.poi.isOutdoor && _intent == AiIntent.indoor) Text(context.t(const LText('Indoors — safe from the rain', 'Trong nhà — tránh mưa')), style: const TextStyle(color: AppColors.accent, fontSize: 12)),
                      ]),
                    ),
                    PrimaryButton(small: true, label: context.t(const LText('Use', 'Chọn')), onPressed: () => widget.onAccept(a.poi)),
                  ]),
                ),
              ),
        ]),
      ),
    );
  }
}

Future<void> _showMembersSheet(BuildContext context, WidgetRef ref, String tripId) async {
  final dio = ref.read(dioProvider);
  var members = <Map<String, dynamic>>[];
  try {
    members = ((await dio.get<List<dynamic>>('/trips/$tripId/members')).data ?? []).cast<Map<String, dynamic>>();
  } catch (_) {}
  if (!context.mounted) return;
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => StatefulBuilder(
      builder: (c, setSt) => Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + MediaQuery.viewInsetsOf(c).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.t(const LText('Group members', 'Thành viên chuyến đi')), style: Theme.of(c).textTheme.titleLarge),
          const SizedBox(height: 10),
          for (final m in members)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(backgroundColor: AppColors.accentSoft, child: Text('${m['name']}'.characters.first.toUpperCase(), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700))),
              title: Text('${m['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${m['email'] ?? m['role']}'),
              trailing: m['role'] == 'owner'
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, color: AppColors.danger),
                      onPressed: () async {
                        await dio.delete<void>('/trips/$tripId/members/${m['id']}');
                        members = ((await dio.get<List<dynamic>>('/trips/$tripId/members')).data ?? []).cast<Map<String, dynamic>>();
                        setSt(() {});
                      },
                    ),
            ),
          const Divider(),
          TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: c.t(const LText('Invite by email (optional)', 'Mời theo email (tuỳ chọn)')))),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: nameCtrl, decoration: InputDecoration(labelText: c.t(const LText('Member name', 'Tên thành viên'))))),
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 50)),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty && emailCtrl.text.trim().isEmpty) return;
                await dio.post<void>('/trips/$tripId/members', data: {
                  if (nameCtrl.text.trim().isNotEmpty) 'name': nameCtrl.text.trim(),
                  if (emailCtrl.text.trim().isNotEmpty) 'email': emailCtrl.text.trim(),
                });
                nameCtrl.clear();
                emailCtrl.clear();
                members = ((await dio.get<List<dynamic>>('/trips/$tripId/members')).data ?? []).cast<Map<String, dynamic>>();
                setSt(() {});
              },
              child: Text(c.t(const LText('Add', 'Thêm'))),
            ),
          ]),
        ]),
      ),
    ),
  );
}
