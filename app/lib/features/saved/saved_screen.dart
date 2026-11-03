import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/pois.dart';
import '../../data/repositories.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/poi_card.dart';
import '../trip/add_to_trip_sheet.dart';

/// Địa điểm đã lưu (wishlist) từ Feed — thêm nhanh vào chuyến đi.
class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(savedProvider).toList();
    final pois = [for (final id in ids) ?poiOrNull(id)];

    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.canPop() ? context.pop() : context.go('/me')), title: Text(context.t(const LText('Saved places', 'Địa điểm đã lưu')))),
      body: pois.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.favorite_border_rounded, size: 56, color: AppColors.muted),
                  const SizedBox(height: 14),
                  Text(context.t(const LText('Nothing saved yet', 'Chưa lưu địa điểm nào')), style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(context.t(const LText('Tap the heart on any place in Explore to keep it here.', 'Chạm trái tim ở bất kỳ địa điểm nào trong Khám phá để lưu vào đây.')), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, height: 1.4)),
                  const SizedBox(height: 18),
                  OutlinedButton(onPressed: () => context.go('/explore'), child: Text(context.t(const LText('Go to Explore', 'Đi tới Khám phá')))),
                ]),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: pois.length,
              separatorBuilder: (_, _) => const SizedBox(height: 26),
              itemBuilder: (_, i) => PoiCard(
                poi: pois[i],
                saved: true,
                onSave: () => ref.read(savedProvider.notifier).toggle(pois[i].id),
                onAdd: () => showAddToTripSheet(context, pois[i]),
              ),
            ),
    );
  }
}
