import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Nút hành động tròn ở tiêu đề trang (có thể kèm chấm đỏ).
class HeaderAction extends StatelessWidget {
  const HeaderAction({super.key, required this.icon, required this.onTap, this.tooltip, this.badge = false});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool badge;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Tooltip(
          message: tooltip ?? '',
          child: Material(
            color: AppColors.surface,
            shape: CircleBorder(side: BorderSide(color: AppColors.line.withValues(alpha: 0.8), width: 0.8)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 42,
                height: 42,
                child: Stack(alignment: Alignment.center, children: [
                  Icon(icon, size: 20, color: AppColors.ink),
                  if (badge) Positioned(right: 9, top: 9, child: Container(width: 9, height: 9, decoration: BoxDecoration(color: AppColors.danger, shape: BoxShape.circle, border: Border.all(color: AppColors.surface, width: 1.5)))),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// Tiêu đề trang thống nhất: tiêu đề lớn + dòng ngữ cảnh + các nút hành động tròn tinh gọn.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.actions = const []});
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 14, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.4, height: 1.15)),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 13.5)),
              ],
            ]),
          ),
          ...actions,
        ]),
      );
}
