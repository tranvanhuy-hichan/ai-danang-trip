import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../data/pois.dart';
import '../../data/repositories.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/format.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/photo.dart';
import '../../shared/widgets/reveal.dart';

class TripsScreen extends ConsumerWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final trips = ref.watch(tripsProvider);
    final locale = Localizations.localeOf(context).toString();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PageHeader(
            title: l10n.yourTrips,
            subtitle: trips.isEmpty
                ? context.t(const LText('Plan your first trip with AI', 'Lập chuyến đi đầu tiên cùng AI'))
                : '${trips.length} ${context.t(trips.length == 1 ? const LText('trip', 'chuyến đi') : const LText('trips', 'chuyến đi'))}${trips.any((t) => t.pendingProposals.isNotEmpty) ? ' · ${trips.fold(0, (a, t) => a + t.pendingProposals.length)} ${context.t(const LText('AI suggestions', 'đề xuất của AI'))}' : ''}',
            actions: [
              HeaderAction(icon: Icons.notifications_none_rounded, badge: trips.any((t) => t.pendingProposals.isNotEmpty), onTap: () => context.push('/notifications')),
              HeaderAction(icon: Icons.confirmation_number_outlined, onTap: () => context.push('/wallet')),
            ],
          ),
          Expanded(
            child: trips.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.luggage_outlined, size: 56, color: AppColors.muted),
                        const SizedBox(height: 12),
                        Text(l10n.noTrips, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                        const SizedBox(height: 6),
                        Text(context.t(const LText('Tell us who is travelling and what you like — the AI plans the rest.', 'Cho chúng tôi biết ai đi và bạn thích gì — AI lo phần còn lại.')), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, height: 1.4)),
                      ]),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                    itemCount: trips.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 22),
                    itemBuilder: (_, i) {
                      final t = trips[i];
                      final cover = poiById(t.days.first.items.first.poiId);
                      final pending = t.pendingProposals.length;
                      final stops = t.days.fold(0, (a, d) => a + d.items.length);
                      return Reveal(
                        index: i,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => context.push('/trip/${t.id}'),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Photo(
                              cover.image,
                              aspectRatio: 16 / 9,
                              child: Stack(children: [
                                const Positioned.fill(child: DecoratedBox(decoration: photoScrimBottom)),
                                if (pending > 0)
                                  Positioned(
                                    top: 10,
                                    left: 10,
                                    child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(4)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.auto_awesome_rounded, size: 13, color: Colors.white), const SizedBox(width: 4), Text('$pending ${context.t(const LText('suggestion', 'đề xuất'))}', style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700))])),
                                  ),
                                Positioned(left: 14, right: 14, bottom: 12, child: Text(t.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 20))),
                              ]),
                            ),
                            const SizedBox(height: 10),
                            Text('${DateFormat.MMMd(locale).format(t.days.first.date)} – ${DateFormat.MMMd(locale).format(t.days.last.date)} · $stops ${context.t(const LText('stops', 'điểm dừng'))}', style: const TextStyle(color: AppColors.muted, fontSize: 13.5)),
                            const SizedBox(height: 2),
                            Text('${formatVnd(t.totalCostEst)} / ${formatVnd(t.budget)}', style: TextStyle(fontWeight: FontWeight.w700, color: t.totalCostEst > t.budget ? AppColors.danger : AppColors.ink)),
                          ]),
                        ),
                      );
                    },
                  ),
          ),
          if (trips.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: PrimaryButton(icon: Icons.add_rounded, label: l10n.newTrip, onPressed: () => context.push('/trip/new')),
            ),
        ]),
      ),
    );
  }
}
