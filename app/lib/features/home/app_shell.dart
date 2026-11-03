import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/repositories.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/nav_bar.dart';

/// Khoảng đệm cuối danh sách cuộn.
const navClearance = 24.0;

/// Khung tab du khách: Trang chủ · Khám phá · [nút giữa: Chuyến đi mới] · Lịch trình · Tài khoản. Chat mở từ Home.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pending = ref.watch(tripsProvider).any((t) => t.pendingProposals.isNotEmpty);
    NavEntry entry(int i, IconData icon, IconData active, String label, {bool badge = false}) => NavEntry(
          icon: icon,
          activeIcon: active,
          label: label,
          selected: shell.currentIndex == i,
          badge: badge,
          onTap: () => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        );

    return Scaffold(
      body: shell,
      bottomNavigationBar: AppNavBar(
        entries: [
          entry(0, Icons.home_outlined, Icons.home_rounded, l10n.navHome),
          entry(1, Icons.explore_outlined, Icons.explore_rounded, l10n.navExplore),
          entry(2, Icons.luggage_outlined, Icons.luggage_rounded, l10n.navTrip, badge: pending), // chấm đỏ khi AI có đề xuất mới
          entry(3, Icons.person_outline_rounded, Icons.person_rounded, l10n.navMe),
        ],
        // Nút nổi ở giữa: tạo chuyến đi mới từ bất kỳ tab nào
        center: NavCenterAction(icon: Icons.add_rounded, label: l10n.newTrip, onTap: () => context.push('/trip/new')),
      ),
    );
  }
}
