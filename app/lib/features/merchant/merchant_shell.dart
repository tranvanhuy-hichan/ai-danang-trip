import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shared/lang.dart';
import '../../shared/widgets/nav_bar.dart';

/// Khung điều hướng của Merchant Portal (3 tab) — cùng kiểu thanh điều hướng với app du khách.
class MerchantShell extends StatelessWidget {
  const MerchantShell({super.key, required this.shell});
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
        entry(0, Icons.insights_outlined, Icons.insights_rounded, context.t(const LText('Overview', 'Tổng quan'))),
        entry(1, Icons.storefront_outlined, Icons.storefront_rounded, context.t(const LText('My places', 'Địa điểm'))),
        entry(2, Icons.business_center_outlined, Icons.business_center_rounded, context.t(const LText('Business', 'Kinh doanh'))),
        entry(3, Icons.person_outline_rounded, Icons.person_rounded, context.t(const LText('Account', 'Tài khoản'))),
      ]),
    );
  }
}
