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
    final notifications = ref.watch(notificationsProvider).where((n) => n.tripId != null).length;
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

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // ---- Banner ảnh + ô tìm kiếm ---------------------------------------
          Stack(clipBehavior: Clip.none, children: [
            SizedBox(
              height: 300,
              child: Stack(fit: StackFit.expand, children: [
                const Photo('assets/images/hero.jpg', radius: 0, alignment: Alignment(-0.35, 0)),
                const DecoratedBox(decoration: photoScrimTop),
                const DecoratedBox(decoration: photoScrimBottom),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 8, 56),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(l10n.appName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17))),
                        IconButton(tooltip: l10n.language, onPressed: () => showLanguageSheet(context), icon: const Icon(Icons.language_rounded, color: Colors.white)),
                        Stack(children: [
                          IconButton(onPressed: () => context.push('/notifications'), icon: const Icon(Icons.notifications_none_rounded, color: Colors.white)),
                          if (notifications > 0) Positioned(right: 8, top: 8, child: Container(width: 10, height: 10, decoration: BoxDecoration(color: AppColors.danger, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)))),
                        ]),
                      ]),
                      const Spacer(),
                      Text(l10n.homeGreeting, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 28, height: 1.15)),
                      const SizedBox(height: 4),
                      Text(l10n.homeSubtitle, style: const TextStyle(color: Colors.white, fontSize: 15.5)),
                    ]),
                  ),
                ),
              ]),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: -26,
              child: Material(
                color: Colors.white,
                elevation: 3,
                shadowColor: Colors.black38,
                borderRadius: BorderRadius.circular(AppRadius.medium),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                  onTap: () => context.push('/search'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                    child: Row(children: [
                      const Icon(Icons.search_rounded, color: AppColors.accent),
                      const SizedBox(width: 12),
                      Expanded(child: Text(l10n.searchHint, style: const TextStyle(color: AppColors.muted, fontSize: 15))),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 46),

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
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(children: [
                        Container(width: 52, height: 52, decoration: BoxDecoration(color: c.$4, borderRadius: BorderRadius.circular(AppRadius.medium)), child: Icon(c.$1, color: c.$3, size: 26)),
                        const SizedBox(height: 6),
                        Text(c.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 14),

          // ---- Hôm nay ở Đà Nẵng: thời tiết + sự kiện ----------------------------
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Reveal(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
                child: Row(children: [
                  Icon(weatherIcon(weather), color: weatherColor(weather), size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${context.t(const LText('Today in Da Nang', 'Hôm nay ở Đà Nẵng'))} · ${weather.tempC}°', style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${lang == 'vi' ? weather.summaryVi : weather.summary} · ${context.t(const LText('rain', 'mưa'))} ${weather.rainChance}%', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    ]),
                  ),
                  TextButton(
                    onPressed: () => openPoi(context, dragon, 'home-event'),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.local_fire_department_rounded, size: 16, color: AppColors.sun), const SizedBox(width: 4), Text(context.t(const LText('Fire show', 'Phun lửa')))]),
                  ),
                ]),
              ),
            ),
          ),

          // ---- Tiếp tục chuyến đi ----------------------------------------------------
          if (continueTrip != null) ...[
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Reveal(
                index: 1,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                  onTap: () => context.push('/trip/${continueTrip.id}'),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(AppRadius.medium)),
                    child: Row(children: [
                      SizedBox(width: 56, height: 56, child: Photo(poiById(continueTrip.days.first.items.first.poiId).image)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(context.t(const LText('Continue planning', 'Tiếp tục lập kế hoạch')), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700, fontSize: 12.5)),
                          Text(continueTrip.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                          if (continueTrip.pendingProposals.isNotEmpty) Text('${continueTrip.pendingProposals.length} ${context.t(const LText('AI suggestion waiting', 'đề xuất của AI đang chờ'))}', style: const TextStyle(color: AppColors.danger, fontSize: 12.5, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                      const Icon(Icons.arrow_forward_rounded, color: AppColors.accent),
                    ]),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),

          // ---- Gợi ý cho bạn ----------------------------------------------------------
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 12, 0),
            child: Row(children: [
              Expanded(child: Text(l10n.suggestedForYou, style: Theme.of(context).textTheme.titleLarge)),
              TextButton(onPressed: () => context.go('/explore'), child: Text(l10n.seeMore)),
            ]),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 236,
            child: feed.when(
              data: (pois) => ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: pois.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (_, i) => Reveal(index: i, dy: 0, child: PoiTile(poi: pois[i])),
              ),
              loading: () => ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: 3,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (_, _) => const SizedBox(width: 200, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [AspectRatio(aspectRatio: 4 / 3, child: Skeleton(height: double.infinity, radius: AppRadius.medium)), SizedBox(height: 10), Skeleton(width: 150, height: 16), SizedBox(height: 6), Skeleton(width: 100, height: 12)])),
              ),
              error: (_, _) => Center(child: Text(l10n.errorGeneric)),
            ),
          ),
          const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Divider()),

          // ---- Tạo chuyến đi ---------------------------------------------------------
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l10n.describeTrip, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(l10n.aiGeneratedNote, style: const TextStyle(color: AppColors.muted, height: 1.4)),
              const SizedBox(height: 16),
              PrimaryButton(icon: Icons.add_location_alt_rounded, label: l10n.newTrip, onPressed: () => context.push('/trip/new')),
            ]),
          ),
          const Padding(padding: EdgeInsets.only(top: 20), child: Divider()),

          // ---- Lối tắt ------------------------------------------------------------------
          _ListRow(icon: Icons.support_agent_outlined, title: l10n.localGuide, subtitle: l10n.askGuideHint, onTap: () => context.push('/chat')),
          _ListRow(icon: Icons.confirmation_number_outlined, title: context.t(const LText('Tickets & vouchers', 'Vé & voucher')), onTap: () => context.push('/wallet')),
          _ListRow(icon: Icons.favorite_border_rounded, title: context.t(const LText('Saved places', 'Địa điểm đã lưu')), onTap: () => context.push('/saved')),
          const SizedBox(height: 16),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text(l10n.mockDataNote, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 12))),
        ],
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
