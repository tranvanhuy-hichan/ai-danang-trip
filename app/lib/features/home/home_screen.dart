import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/poi_utils.dart';
import '../../data/pois.dart';
import '../../data/repositories.dart';
import '../../data/trip_engine.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/language_sheet.dart';
import '../../shared/widgets/photo.dart';
import '../../shared/widgets/poi_card.dart';
import '../../shared/widgets/reveal.dart';
import '../explore/explore_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final feed = ref.watch(feedProvider);
    final trips = ref.watch(tripsProvider);
    final notifications = ref.watch(notificationsProvider.select((items) => items.where((n) => n.tripId != null).length));
    final lang = context.lang;
    final now = DateTime.now();
    final weather = weatherForDate(now);

    // (icon, nhãn, màu icon, nền pastel, bộ lọc Explore)
    final categories = [
      (Icons.restaurant_rounded, l10n.interestFood, AppColors.sun, AppColors.sunSoft, ExploreFilter.food),
      (Icons.beach_access_rounded, l10n.interestBeach, AppColors.accent, AppColors.accentSoft, ExploreFilter.beach),
      (Icons.account_balance_rounded, l10n.interestCulture, AppColors.teal, AppColors.tealSoft, ExploreFilter.culture),
      (Icons.explore_rounded, l10n.navExplore, AppColors.indigo, AppColors.indigoSoft, ExploreFilter.all),
    ];

    final continueTrip = trips.isEmpty ? null : trips.first;
    final dragon = poiById('dragon-bridge');

    return Container(
      // Nền xanh nhạt dần sang trắng như mẫu thiết kế
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFDCEAFF), Color(0xFFF1F6FF), Colors.white], stops: [0, 0.35, 0.7])),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(tooltip: l10n.language, icon: const Icon(Icons.language_rounded, color: AppColors.muted, size: 22), onPressed: () => showLanguageSheet(context)),
          title: Text(l10n.appName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.ink)),
          actions: [
            Stack(children: [
              IconButton(icon: const Icon(Icons.notifications_rounded, color: AppColors.accent, size: 25), onPressed: () => context.push('/notifications')),
              if (notifications > 0) Positioned(right: 9, top: 9, child: Container(width: 10, height: 10, decoration: BoxDecoration(color: AppColors.danger, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)))),
            ]),
            const SizedBox(width: 4),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            // ---- Banner tràn viền: lời chào, rồi ô tìm kiếm nằm trong ảnh (xếp theo luồng, không chồng nhau) ----
            SizedBox(
              height: 300,
              child: Stack(fit: StackFit.expand, children: [
                const Photo('assets/images/hero.jpg', radius: 0, alignment: Alignment(-0.35, 0)),
                const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x000A2540), Color(0xD90A2540)], stops: [0.3, 1]))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
                    Text(l10n.homeGreeting, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 28, height: 1.1)),
                    const SizedBox(height: 4),
                    Text(l10n.homeSubtitle, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 16),
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      elevation: 3,
                      shadowColor: Colors.black38,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(30),
                        onTap: () => context.push('/search'),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          child: Row(children: [
                            const Icon(Icons.search_rounded, color: AppColors.accent, size: 24),
                            const SizedBox(width: 12),
                            Expanded(child: Text(l10n.searchHint, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 15))),
                          ]),
                        ),
                      ),
                    ),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 12),

            // ---- Khối trắng "Lịch trình gợi ý cho bạn": ảnh phủ kín đầu thẻ, tên căn giữa ----
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 0, 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: AppColors.accent.withValues(alpha: 0.14), blurRadius: 20, offset: const Offset(0, 6))],
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Row(children: [
                      Expanded(child: Text(l10n.suggestedForYou, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: AppColors.ink))),
                      TextButton(
                        onPressed: () => context.go('/explore'),
                        style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [Text(l10n.seeMore, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)), const Icon(Icons.chevron_right_rounded, size: 18)]),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 168,
                    child: feed.when(
                      data: (pois) => ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.only(right: 14, bottom: 6, top: 2),
                        itemCount: pois.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, i) => PoiTile(key: ValueKey(pois[i].id), poi: pois[i]),
                      ),
                      loading: () => ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.only(right: 14, bottom: 6, top: 2),
                        itemCount: 3,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, _) => const SizedBox(width: 112, child: Skeleton(height: double.infinity, radius: 16)),
                      ),
                      error: (_, _) => Center(child: Text(l10n.errorGeneric)),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 18),

          // ---- Danh mục -------------------------------------------------------
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              for (final c in categories)
                Expanded(
                  child: InkWell(
                    onTap: () {
                      ref.read(exploreFilterProvider.notifier).set(c.$5);
                      context.go('/explore');
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: c.$4,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: c.$3.withValues(alpha: 0.15)),
                          ),
                          child: Icon(c.$1, color: c.$3, size: 24),
                        ),
                        const SizedBox(height: 6),
                        Text(c.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 12),

          // ---- Hôm nay ở Đà Nẵng: thời tiết + sự kiện ----------------------------
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Reveal(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(children: [
                  Icon(weatherIcon(weather), color: weatherColor(weather), size: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${context.t(const LText('Today in Da Nang', 'Hôm nay ở Đà Nẵng'))} · ${weather.tempC}°', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      Text('${lang == 'vi' ? weather.summaryVi : weather.summary} · ${context.t(const LText('rain', 'mưa'))} ${weather.rainChance}%', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ]),
                  ),
                  TextButton(
                    onPressed: () => openPoi(context, dragon, 'home-event'),
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 10)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.local_fire_department_rounded, size: 15, color: AppColors.sun), const SizedBox(width: 4), Text(context.t(const LText('Fire show', 'Phun lửa')), style: const TextStyle(fontSize: 12.5))]),
                  ),
                ]),
              ),
            ),
          ),

          // ---- Sự kiện sắp diễn ra (gợi ý gần đến ngày) -------------------------
          Builder(builder: (context) {
            final events = ref.watch(catalogEventsProvider).value ?? const [];
            if (events.isEmpty) return const SizedBox.shrink();
            final today = DateTime.now();
            final todayDate = DateTime(today.year, today.month, today.day);
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(context.t(const LText('Upcoming events', 'Sự kiện sắp diễn ra')), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 102,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: events.length > 8 ? 8 : events.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final e = events[i];
                    final d = DateTime.tryParse('${e['date']}');
                    final diff = d == null ? 0 : DateTime(d.year, d.month, d.day).difference(todayDate).inDays;
                    final badge = diff <= 0
                        ? context.t(const LText('Today', 'Hôm nay'))
                        : (diff == 1 ? context.t(const LText('Tomorrow', 'Ngày mai')) : context.t(LText('In $diff days', 'Còn $diff ngày')));
                    final slug = e['poi_slug'] as String?;
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: slug == null ? null : () => context.push('/poi/$slug'),
                      child: Container(
                        width: 230,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppColors.sunSoft, borderRadius: BorderRadius.circular(14)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
                              child: Text(badge, style: const TextStyle(color: AppColors.sun, fontWeight: FontWeight.w800, fontSize: 11)),
                            ),
                            const Spacer(),
                            Text('${e['from'] ?? ''}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.muted)),
                          ]),
                          const Spacer(),
                          Text('${e['title'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          if (slug != null)
                            Text(context.t(const LText('View place →', 'Xem địa điểm →')), style: const TextStyle(color: AppColors.accent, fontSize: 11.5, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    );
                  },
                ),
              ),
            ]);
          }),

          // ---- Cẩm nang Đà Nẵng (Editorial Articles) ---------------------------
          Builder(builder: (context) {
            final articles = ref.watch(catalogArticlesProvider).value ?? const [];
            if (articles.isEmpty) return const SizedBox.shrink();
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(context.t(const LText('Da Nang guides', 'Cẩm nang Đà Nẵng')), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 112,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: articles.length > 8 ? 8 : articles.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final a = articles[i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.medium),
                      onTap: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (c) => DraggableScrollableSheet(
                          expand: false,
                          initialChildSize: 0.65,
                          builder: (_, ctrl) => ListView(
                            controller: ctrl,
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                            children: [
                              Text('${a['title'] ?? ''}', style: Theme.of(c).textTheme.titleLarge),
                              const SizedBox(height: 12),
                              Text('${a['body'] ?? ''}', style: const TextStyle(fontSize: 15, height: 1.6)),
                            ],
                          ),
                        ),
                      ),
                      child: Container(
                        width: 240,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border.all(color: AppColors.line),
                          borderRadius: BorderRadius.circular(AppRadius.medium),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(6)),
                            child: Text('${a['kind'] ?? 'guide'}'.toUpperCase(), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700, fontSize: 10.5)),
                          ),
                          const Spacer(),
                          Text('${a['title'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        ]),
                      ),
                    );
                  },
                ),
              ),
            ]);
          }),

          // ---- Tiếp tục chuyến đi ----------------------------------------------------
          if (continueTrip != null) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Reveal(
                index: 1,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => context.push('/trip/${continueTrip.id}'),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.accent.withValues(alpha: 0.2)),
                    ),
                    child: Row(children: [
                      SizedBox(width: 52, height: 52, child: Photo(poiById(continueTrip.days.first.items.first.poiId).image, radius: 12)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(context.t(const LText('Continue planning', 'Tiếp tục lập kế hoạch')), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700, fontSize: 11.5)),
                          Text(continueTrip.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          if (continueTrip.pendingProposals.isNotEmpty) Text('${continueTrip.pendingProposals.length} ${context.t(const LText('AI suggestion waiting', 'đề xuất của AI đang chờ'))}', style: const TextStyle(color: AppColors.danger, fontSize: 12, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                      const Icon(Icons.arrow_forward_rounded, color: AppColors.accent, size: 18),
                    ]),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          const Divider(),

          // ---- Tạo chuyến đi ---------------------------------------------------------
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l10n.describeTrip, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 17)),
              const SizedBox(height: 4),
              Text(l10n.aiGeneratedNote, style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.35)),
              const SizedBox(height: 12),
              PrimaryButton(icon: Icons.add_location_alt_rounded, label: l10n.newTrip, onPressed: () => context.push('/trip/new')),
            ]),
          ),
          const SizedBox(height: 14),
          const Divider(),

          // ---- Lối tắt ------------------------------------------------------------------
          _ListRow(icon: Icons.support_agent_outlined, title: l10n.localGuide, subtitle: l10n.askGuideHint, onTap: () => context.push('/chat')),
          _ListRow(icon: Icons.confirmation_number_outlined, title: context.t(const LText('Tickets & vouchers', 'Vé & voucher')), onTap: () => context.push('/wallet')),
          _ListRow(icon: Icons.favorite_border_rounded, title: context.t(const LText('Saved places', 'Địa điểm đã lưu')), onTap: () => context.push('/saved')),
          const SizedBox(height: 14),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(l10n.mockDataNote, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 12))),
          ],
        ),
      ),
    );
  }
}

class _ListRow extends StatelessWidget {
  const _ListRow({required this.icon, required this.title, this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(children: [
              Icon(icon, size: 26, color: AppColors.accent),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5)),
                  if (subtitle != null) Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ]),
          ),
        ),
        const Divider(indent: 62),
      ]);
}
