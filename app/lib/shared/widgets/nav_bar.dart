import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class NavEntry {
  const NavEntry({required this.icon, required this.activeIcon, required this.label, required this.selected, required this.onTap, this.badge = false});
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool badge; // chấm đỏ báo có việc cần xem
}

/// Nút hành động nổi ở giữa thanh điều hướng (vd. "Chuyến đi mới").
class NavCenterAction {
  const NavCenterAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// Thanh điều hướng dưới: vạch nhấn xanh ở đỉnh mục đang chọn, bóng đổ nhẹ phía trên (không đường kẻ),
/// và tuỳ chọn một nút hành động nổi ở giữa. Dùng chung cho app du khách và Merchant Portal.
class AppNavBar extends StatelessWidget {
  const AppNavBar({super.key, required this.entries, this.center});
  final List<NavEntry> entries;
  final NavCenterAction? center;

  @override
  Widget build(BuildContext context) {
    // Chèn khoảng trống giữa danh sách để đặt nút nổi
    final half = (entries.length / 2).ceil();
    final left = entries.take(half).toList();
    final right = entries.skip(half).toList();

    Widget item(NavEntry e) => Expanded(
          child: Semantics(
            button: true,
            selected: e.selected,
            label: e.label,
            child: InkWell(
              onTap: e.onTap,
              child: Stack(alignment: Alignment.topCenter, children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  width: e.selected ? 26 : 0,
                  height: 3,
                  decoration: const BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.vertical(bottom: Radius.circular(3))),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 9),
                  child: Column(mainAxisAlignment: MainAxisAlignment.start, children: [
                    Stack(clipBehavior: Clip.none, children: [
                      Icon(e.selected ? e.activeIcon : e.icon, size: 25, color: e.selected ? AppColors.accent : AppColors.muted),
                      if (e.badge) Positioned(right: -2, top: -1, child: Container(width: 9, height: 9, decoration: BoxDecoration(color: AppColors.danger, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)))),
                    ]),
                    const SizedBox(height: 3),
                    Text(e.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: e.selected ? FontWeight.w700 : FontWeight.w500, color: e.selected ? AppColors.accent : AppColors.muted)),
                  ]),
                ),
              ]),
            ),
          ),
        );

    return Container(
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: AppColors.ink.withValues(alpha: 0.07), blurRadius: 18, offset: const Offset(0, -4))]),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
            Row(children: [
              ...left.map(item),
              if (center != null) const SizedBox(width: 84), // chừa chỗ cho nút giữa
              ...right.map(item),
            ]),
            if (center != null)
              Positioned(
                top: -20,
                child: Semantics(
                  button: true,
                  label: center!.label,
                  child: GestureDetector(
                    onTap: center!.onTap,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(color: AppColors.accent, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4), boxShadow: [BoxShadow(color: AppColors.accent.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 5))]),
                        child: Icon(center!.icon, color: Colors.white, size: 28),
                      ),
                      const SizedBox(height: 2),
                      SizedBox(width: 84, child: Text(center!.label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.accent))),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
