import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_theme.dart';
import '../../data/catalog_api.dart';
import '../../data/poi_utils.dart';
import '../../data/pois.dart';
import '../../data/repositories.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/format.dart';
import '../../shared/lang.dart';
import '../../shared/models/poi.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/map_tiles.dart';
import '../../shared/widgets/photo.dart';
import '../../shared/widgets/poi_card.dart';
import '../../shared/widgets/reveal.dart';
import '../trip/add_to_trip_sheet.dart';

/// Chi tiết địa điểm (F08/F09): ảnh thu gọn khi cuộn, văn hoá & mẹo, tiện ích, voucher, đặt vé.
class PoiDetailScreen extends ConsumerWidget {
  const PoiDetailScreen({super.key, required this.poiId, this.heroTag});
  final String poiId;
  final String? heroTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final live = ref.watch(liveCatalogProvider) && !extraPois.any((p) => p.id == poiId);
    final detail = live ? ref.watch(catalogDetailProvider(poiId)) : null;
    final poi = live ? detail?.value ?? catalogPoiOrNull(poiId) : poiOrNull(poiId);
    if (poi == null && detail?.isLoading == true) {
      return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    }
    if (poi == null) return Scaffold(appBar: AppBar(), body: Center(child: Text(l10n.errorGeneric)));

    final lang = context.lang;
    final saved = ref.watch(savedProvider).contains(poi.id);
    final wallet = ref.watch(walletProvider);
    final open = isOpenAt(poi, DateTime.now());
    final fromPrice = poi.ticket?.adult ?? poi.costPerPerson.$1;

    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true,
          stretch: true,
          expandedHeight: 330,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          foregroundColor: AppColors.ink,
          leadingWidth: 64,
          leading: Padding(padding: const EdgeInsets.only(left: 12, top: 4, bottom: 4), child: PhotoIconButton(icon: Icons.arrow_back_rounded, onPressed: () => context.pop())),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 4, top: 4, bottom: 4),
              child: PhotoIconButton(
                icon: Icons.flag_outlined,
                tooltip: context.t(const LText('Report wrong info', 'Báo sai thông tin')),
                onPressed: () => _showReportDialog(context, ref, poi.id),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12, top: 4, bottom: 4),
              child: PhotoIconButton(
                icon: saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                tooltip: l10n.saved,
                onPressed: () {
                  ref.read(savedProvider.notifier).toggle(poi.id);
                  if (!saved && live) ref.read(catalogApiProvider).recordFeedEvent(poi.id, 'save');
                },
              ),
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            stretchModes: const [StretchMode.zoomBackground],
            titlePadding: const EdgeInsetsDirectional.only(start: 64, bottom: 14, end: 64),
            title: Text(poi.nameFor(lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700, fontSize: 17)),
            background: Stack(fit: StackFit.expand, children: [
              Hero(tag: heroTag ?? 'poi-${poi.id}', child: poiPhoto(poi, radius: 0)),
              const DecoratedBox(decoration: photoScrimTop),
              const DecoratedBox(decoration: photoScrimBottom),
              Positioned(
                left: 20,
                right: 20,
                bottom: 22,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    if (poi.verified) PhotoTag(l10n.verifiedLocal),
                    if (poi.sponsored) PhotoTag(l10n.sponsored, color: AppColors.star),
                  ]),
                  const SizedBox(height: 8),
                  Text(poi.nameFor(lang), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 28, height: 1.1)),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.place_rounded, size: 16, color: Colors.white),
                    const SizedBox(width: 4),
                    Text('${poi.area} · ★ ${poi.rating}', style: const TextStyle(color: Colors.white, fontSize: 14)),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Reveal(
                child: Row(children: [
                  _Fact(icon: Icons.schedule_rounded, label: open ? context.t(const LText('Open now', 'Đang mở')) : context.t(const LText('Closed now', 'Đang đóng')), sub: poi.hours == '24h' ? context.t(const LText('24 hours', '24 giờ')) : poi.hours, color: open ? AppColors.teal : AppColors.danger),
                  _Fact(icon: Icons.timelapse_rounded, label: poi.durationMin >= 60 ? '${(poi.durationMin / 60).toStringAsFixed(poi.durationMin % 60 == 0 ? 0 : 1)} h' : '${poi.durationMin} min', sub: context.t(const LText('Suggested visit', 'Thời lượng gợi ý'))),
                  _Fact(icon: Icons.payments_outlined, label: fromPrice == 0 ? context.t(const LText('Free', 'Miễn phí')) : formatVnd(fromPrice), sub: poi.ticket != null ? context.t(const LText('Adult ticket', 'Vé người lớn')) : context.t(const LText('Per person from', 'Mỗi người từ'))),
                ]),
              ),
              const SizedBox(height: 22),
              Reveal(index: 1, child: Text(context.t(poi.blurb), style: const TextStyle(fontSize: 16, height: 1.5))),

              if (poi.event != null) ...[
                const SizedBox(height: 18),
                Reveal(
                  index: 2,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: AppColors.sunSoft, borderRadius: BorderRadius.circular(AppRadius.medium)),
                    child: Row(children: [
                      const Icon(Icons.local_fire_department_rounded, color: AppColors.sun),
                      const SizedBox(width: 12),
                      Expanded(child: Text(context.t(poi.event!), style: const TextStyle(fontWeight: FontWeight.w600))),
                    ]),
                  ),
                ),
              ],

              if (poi.voucher != null) ...[
                const SizedBox(height: 18),
                Reveal(index: 2, child: _VoucherCard(poi: poi, claimed: wallet.vouchers.any((v) => v.poiId == poi.id))),
              ],

              const SizedBox(height: 26),
              Reveal(index: 3, child: _SectionTitle(context.t(const LText('Good for', 'Phù hợp với')))),
              const SizedBox(height: 12),
              Reveal(
                index: 3,
                child: Column(children: [
                  _ScoreBar(label: context.t(const LText('Families & kids', 'Gia đình & trẻ nhỏ')), value: poi.familyScore, color: AppColors.teal),
                  const SizedBox(height: 12),
                  _ScoreBar(label: context.t(const LText('Strollers & easy access', 'Xe đẩy & dễ tiếp cận')), value: poi.accessScore, color: AppColors.accent),
                  const SizedBox(height: 8),
                  Text(context.t(const LText('Scores are estimates from our data and not yet verified on site.', 'Điểm là ước tính từ dữ liệu của chúng tôi, chưa được xác minh tại chỗ.')), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ]),
              ),

              if (poi.amenities.isNotEmpty) ...[
                const SizedBox(height: 26),
                Reveal(index: 4, child: _SectionTitle(context.t(const LText('Facilities', 'Tiện ích')))),
                const SizedBox(height: 12),
                Reveal(
                  index: 4,
                  child: Wrap(spacing: 10, runSpacing: 10, children: [
                    for (final a in poi.amenities.where(amenityInfo.containsKey))
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.medium)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(amenityInfo[a]!.icon, size: 18, color: AppColors.accent),
                          const SizedBox(width: 8),
                          Text(context.t(amenityInfo[a]!.label), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
                        ]),
                      ),
                  ]),
                ),
              ],

              if (poi.story != null) ...[
                const SizedBox(height: 26),
                Reveal(index: 5, child: _SectionTitle(context.t(const LText('Local story & etiquette', 'Câu chuyện & phép lịch sự')))),
                const SizedBox(height: 12),
                Reveal(index: 5, child: _CultureCard(poi: poi)),
              ],

              Builder(builder: (context) {
                final evs = ref.watch(poiEventsProvider(poi.id)).value ?? const [];
                if (evs.isEmpty) return const SizedBox.shrink();
                String freqLabel(String? rrule, String startAt) {
                  if (rrule == null || rrule.isEmpty) return startAt.substring(0, 10);
                  if (rrule.contains('FREQ=DAILY')) return context.t(const LText('Daily', 'Hằng ngày'));
                  if (rrule.contains('FREQ=WEEKLY')) return '${context.t(const LText('Weekly', 'Hằng tuần'))} (${rrule.split('BYDAY=').last})';
                  if (rrule.contains('FREQ=MONTHLY')) return '${context.t(const LText('Monthly', 'Hằng tháng'))} (${rrule.split('BYMONTHDAY=').last})';
                  return rrule;
                }
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const SizedBox(height: 26),
                  _SectionTitle(context.t(const LText('Special events here', 'Sự kiện đặc biệt tại đây'))),
                  const SizedBox(height: 10),
                  for (final e in evs)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: AppColors.sunSoft, borderRadius: BorderRadius.circular(AppRadius.medium)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          const Icon(Icons.celebration_rounded, color: AppColors.sun, size: 18),
                          const SizedBox(width: 8),
                          Expanded(child: Text('${e['title'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                        ]),
                        const SizedBox(height: 4),
                        Text(
                          '${freqLabel(e['rrule'] as String?, '${e['start_at']}')} · ${e['from'] ?? ''}–${e['to'] ?? ''}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink),
                        ),
                        if ((e['description'] as String? ?? '').isNotEmpty)
                          Padding(padding: const EdgeInsets.only(top: 4), child: Text('${e['description']}', style: const TextStyle(fontSize: 13, color: AppColors.muted))),
                        if ((e['upcoming_dates'] as List?)?.isNotEmpty == true)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '${context.t(const LText('Next dates', 'Ngày sắp tới'))}: ${(e['upcoming_dates'] as List).take(3).join(', ')}',
                              style: const TextStyle(fontSize: 12, color: AppColors.accent, fontWeight: FontWeight.w600),
                            ),
                          ),
                      ]),
                    ),
                ]);
              }),

              const SizedBox(height: 26),
              Reveal(index: 6, child: _SectionTitle(context.t(const LText('Location', 'Vị trí')))),
              const SizedBox(height: 12),
              Reveal(
                index: 6,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                  child: SizedBox(
                    height: 170,
                    child: Stack(children: [
                      FlutterMap(
                        options: MapOptions(initialCenter: LatLng(poi.lat, poi.lng), initialZoom: 14.2, interactionOptions: const InteractionOptions(flags: InteractiveFlag.none)),
                        children: [
                          osmTileLayer(),
                          MarkerLayer(markers: [Marker(point: LatLng(poi.lat, poi.lng), width: 44, height: 44, child: const Icon(Icons.location_on_rounded, color: AppColors.danger, size: 40))]),
                        ],
                      ),
                      const MapAttribution(),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.line))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Row(children: [
              if (poi.bookable) ...[
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.accent), foregroundColor: AppColors.accent),
                    onPressed: () => showAddToTripSheet(context, poi),
                    child: Text(l10n.addToTrip, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: PrimaryButton(icon: Icons.confirmation_number_outlined, label: context.t(const LText('Book ticket', 'Đặt vé')), onPressed: () => context.push('/poi/${poi.id}/book'))),
              ] else
                Expanded(child: PrimaryButton(icon: Icons.add_rounded, label: l10n.addToTrip, onPressed: () => showAddToTripSheet(context, poi))),
            ]),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: Theme.of(context).textTheme.titleLarge);
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.sub, this.color});
  final IconData icon;
  final String label;
  final String sub;
  final Color? color;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Icon(icon, color: color ?? AppColors.accent, size: 24),
          const SizedBox(height: 6),
          Text(label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: color)),
          const SizedBox(height: 2),
          Text(sub, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ]),
      );
}

class _ScoreBar extends StatelessWidget {
  const _ScoreBar({required this.label, required this.value, required this.color});
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500))),
          Text('$value/100', style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value / 100),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (_, v, _) => ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: v, minHeight: 7, backgroundColor: AppColors.line, color: color)),
        ),
      ]);
}

class _VoucherCard extends ConsumerWidget {
  const _VoucherCard({required this.poi, required this.claimed});
  final Poi poi;
  final bool claimed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = poi.voucher!;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(AppRadius.medium), border: Border.all(color: AppColors.accent.withValues(alpha: 0.3))),
      child: Row(children: [
        const Icon(Icons.local_offer_rounded, color: AppColors.accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.t(v.title), style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(context.t(v.description), style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
          ]),
        ),
        const SizedBox(width: 8),
        claimed
            ? TextButton(onPressed: () => context.push('/wallet'), child: Text(context.t(const LText('In wallet', 'Trong ví'))))
            : PrimaryButton(
                small: true,
                label: context.t(const LText('Claim', 'Nhận')),
                onPressed: () {
                  ref.read(walletProvider.notifier).claimVoucher(poi.id, v.code);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Voucher added to your wallet', 'Đã thêm voucher vào ví'))), action: SnackBarAction(label: context.t(const LText('Open', 'Mở')), textColor: Colors.white, onPressed: () => context.push('/wallet'))));
                },
              ),
      ]),
    );
  }
}

/// Câu chuyện + mẹo văn hoá, kèm "audio guide" mô phỏng (chưa có giọng đọc thật — cần TTS ở backend).
class _CultureCard extends StatefulWidget {
  const _CultureCard({required this.poi});
  final Poi poi;

  @override
  State<_CultureCard> createState() => _CultureCardState();
}

class _CultureCardState extends State<_CultureCard> with SingleTickerProviderStateMixin {
  late final AnimationController _audio = AnimationController(vsync: this, duration: const Duration(seconds: 24));

  @override
  void dispose() {
    _audio.dispose();
    super.dispose();
  }

  void _toggle() => setState(() => _audio.isAnimating ? _audio.stop() : (_audio.value >= 1 ? _audio.forward(from: 0) : _audio.forward()));

  @override
  Widget build(BuildContext context) {
    final poi = widget.poi;
    return Container(
      decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          GestureDetector(
            onTap: _toggle,
            child: Container(width: 44, height: 44, decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle), child: Icon(_audio.isAnimating ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.t(const LText('Audio guide', 'Hướng dẫn âm thanh')), style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              AnimatedBuilder(animation: _audio, builder: (_, _) => ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(value: _audio.value, minHeight: 4, backgroundColor: AppColors.line, color: AppColors.accent))),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Text(context.t(poi.story!), style: const TextStyle(height: 1.55, fontSize: 15)),
        if (poi.tips.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 12),
          for (final t in poi.tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.tips_and_updates_outlined, size: 16, color: AppColors.sun)),
                const SizedBox(width: 10),
                Expanded(child: Text(context.t(t), style: const TextStyle(fontSize: 14, height: 1.45))),
              ]),
            ),
        ],
        Text(context.t(const LText('Audio is a simulation in this demo.', 'Âm thanh chỉ là mô phỏng trong bản demo.')), style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
      ]),
    );
  }
}

Future<void> _showReportDialog(BuildContext context, WidgetRef ref, String slug) async {
  final ctrl = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(c.t(const LText('Report inaccurate info', 'Báo sai thông tin'))),
      content: TextField(
        controller: ctrl,
        maxLines: 3,
        decoration: InputDecoration(hintText: c.t(const LText('Closed, wrong price, wrong address...', 'Đóng cửa, sai giá, sai địa chỉ...'))),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(c.t(const LText('Submit', 'Gửi')))),
      ],
    ),
  );
  if (ok == true && ctrl.text.trim().length >= 5) {
    try {
      await ref.read(catalogApiProvider).reportPoi(slug, ctrl.text.trim());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Thank you! Admin will review your report.', 'Cảm ơn bạn! Quản trị viên sẽ kiểm tra.')))));
      }
    } catch (_) {}
  }
}
