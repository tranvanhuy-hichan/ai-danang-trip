import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/poi_utils.dart';
import '../../data/repositories.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/lang.dart';
import '../../shared/models/poi.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/poi_card.dart';
import '../../shared/widgets/reveal.dart';
import '../trip/add_to_trip_sheet.dart';

enum ExploreFilter { all, food, beach, culture }

/// Bộ lọc chủ đề đang chọn (Home đặt trước khi chuyển sang Explore).
class ExploreFilterController extends Notifier<ExploreFilter> {
  @override
  ExploreFilter build() => ExploreFilter.all;
  void set(ExploreFilter f) => state = f;
}

final exploreFilterProvider = NotifierProvider<ExploreFilterController, ExploreFilter>(ExploreFilterController.new);

bool _topic(ExploreFilter f, Poi p) => switch (f) {
      ExploreFilter.all => true,
      ExploreFilter.food => const {'restaurant', 'cafe', 'market'}.contains(p.type),
      ExploreFilter.beach => p.type == 'beach',
      ExploreFilter.culture => const {'temple', 'museum', 'craft_village', 'attraction'}.contains(p.type),
    };

/// Feed khám phá (F08/F16): lọc theo chủ đề + gia đình/xe đẩy/trong nhà/đang mở; lưu và thêm vào chuyến đi.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  bool _family = false, _stroller = false, _indoor = false, _openNow = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filter = ref.watch(exploreFilterProvider);
    final feed = ref.watch(feedProvider);
    final hasSaved = ref.watch(savedProvider.select((items) => items.isNotEmpty));
    final labels = {ExploreFilter.all: l10n.filterAll, ExploreFilter.food: l10n.interestFood, ExploreFilter.beach: l10n.interestBeach, ExploreFilter.culture: l10n.interestCulture};
    final now = DateTime.now();

    Widget toggle(String label, IconData icon, bool on, VoidCallback tap) => GestureDetector(
          onTap: tap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: on ? AppColors.accentSoft : Colors.white, border: Border.all(color: on ? AppColors.accent : AppColors.line, width: on ? 1.5 : 1), borderRadius: BorderRadius.circular(AppRadius.medium)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 16, color: on ? AppColors.accent : AppColors.muted), const SizedBox(width: 6), Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? AppColors.accent : AppColors.ink))]),
          ),
        );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PageHeader(
            title: l10n.navExplore,
            subtitle: context.t(const LText('Places picked for you in Da Nang', 'Địa điểm chọn cho bạn ở Đà Nẵng')),
            actions: [
              HeaderAction(icon: Icons.search_rounded, tooltip: l10n.searchHint, onTap: () => context.push('/search')),
              HeaderAction(icon: Icons.favorite_border_rounded, tooltip: l10n.saved, badge: hasSaved, onTap: () => context.push('/saved')),
            ],
          ),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: ExploreFilter.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 24),
              itemBuilder: (_, i) {
                final f = ExploreFilter.values[i];
                final on = f == filter;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => ref.read(exploreFilterProvider.notifier).set(f),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: on ? AppColors.accent : Colors.transparent, width: 2.5))),
                    child: Text(labels[f]!, style: TextStyle(fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: on ? AppColors.accent : AppColors.muted, fontSize: 15)),
                  ),
                );
              },
            ),
          ),
          const Divider(),
          SizedBox(
            height: 52,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8), children: [
              toggle(context.t(const LText('Family friendly', 'Hợp gia đình')), Icons.family_restroom_rounded, _family, () => setState(() => _family = !_family)),
              const SizedBox(width: 8),
              toggle(context.t(const LText('Stroller friendly', 'Dễ đi xe đẩy')), Icons.stroller_rounded, _stroller, () => setState(() => _stroller = !_stroller)),
              const SizedBox(width: 8),
              toggle(context.t(const LText('Indoor', 'Trong nhà')), Icons.roofing_rounded, _indoor, () => setState(() => _indoor = !_indoor)),
              const SizedBox(width: 8),
              toggle(context.t(const LText('Open now', 'Đang mở')), Icons.schedule_rounded, _openNow, () => setState(() => _openNow = !_openNow)),
            ]),
          ),
          Expanded(
            child: feed.when(
              loading: () => ListView(padding: const EdgeInsets.all(20), children: [
                for (var i = 0; i < 2; i++) ...[
                  const AspectRatio(aspectRatio: 4 / 3, child: Skeleton(radius: AppRadius.medium, height: double.infinity)),
                  const SizedBox(height: 12),
                  const Skeleton(width: 220, height: 18),
                  const SizedBox(height: 8),
                  const Skeleton(width: 140, height: 14),
                  const SizedBox(height: 26),
                ],
              ]),
              error: (_, _) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(l10n.errorGeneric), TextButton(onPressed: () => ref.invalidate(feedProvider), child: Text(l10n.retry))])),
              data: (all) {
                final pois = all.where((p) => _topic(filter, p) && (!_family || p.familyScore >= 75) && (!_stroller || p.accessScore >= 65) && (!_indoor || !p.isOutdoor) && (!_openNow || isOpenAt(p, now))).toList();
                if (pois.isEmpty) {
                  return Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(context.t(const LText('No places match these filters.', 'Không có địa điểm nào khớp bộ lọc.')), style: const TextStyle(color: AppColors.muted, fontSize: 16))));
                }
                return ListView.separated(
                  // ignore: deprecated_member_use
                  cacheExtent: 1200, // dựng/giải mã ảnh trước khi cuộn tới
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  itemCount: pois.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 28),
                  itemBuilder: (_, i) => _ExplorePoiCard(key: ValueKey(pois[i].id), poi: pois[i]),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}


class _ExplorePoiCard extends ConsumerWidget {
  const _ExplorePoiCard({super.key, required this.poi});
  final Poi poi;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PoiCard(
        poi: poi,
        saved: ref.watch(savedProvider.select((items) => items.contains(poi.id))),
        onSave: () => ref.read(savedProvider.notifier).toggle(poi.id),
        onAdd: () => showAddToTripSheet(context, poi),
      );
}
