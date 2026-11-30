import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shared/lang.dart';
import '../../shared/widgets/nav_bar.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    NavEntry entry(int i, IconData icon, IconData active, String label) => NavEntry(
          icon: icon,
          activeIcon: active,
          label: label,
          selected: shell.currentIndex == i,
          onTap: () => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        );
    return Scaffold(
      body: shell,
      bottomNavigationBar: AppNavBar(entries: [
        entry(0, Icons.dashboard_outlined, Icons.dashboard_rounded, context.t(const LText('Overview', 'Tổng quan'))),
        entry(1, Icons.verified_user_outlined, Icons.verified_user_rounded, context.t(const LText('Moderation', 'Kiểm duyệt'))),
        entry(2, Icons.library_books_outlined, Icons.library_books_rounded, context.t(const LText('Content', 'Dữ liệu'))),
        entry(3, Icons.admin_panel_settings_outlined, Icons.admin_panel_settings_rounded, context.t(const LText('System', 'Hệ thống'))),
      ]),
    );
  }
}
