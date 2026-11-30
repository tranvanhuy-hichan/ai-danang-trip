import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories.dart';
import '../../shared/lang.dart';

/// Thông báo: đề xuất thích ứng của agent (thời tiết/sự kiện), ưu đãi, nhắc việc.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(notificationsProvider);

    (IconData, Color, Color) style(String kind) => switch (kind) {
          'weather' => (Icons.umbrella_rounded, AppColors.accent, AppColors.accentSoft),
          'event' => (Icons.local_fire_department_rounded, AppColors.sun, AppColors.sunSoft),
          'voucher' => (Icons.local_offer_rounded, AppColors.teal, AppColors.tealSoft),
          _ => (Icons.notifications_rounded, AppColors.indigo, AppColors.indigoSoft),
        };

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.pop()),
        title: Text(context.t(const LText('Notifications', 'Thông báo'))),
        actions: [
          TextButton(
            onPressed: () => ref.read(serverNotificationsProvider.notifier).markAllRead(),
            child: Text(context.t(const LText('Mark all read', 'Đọc tất cả'))),
          ),
        ],
      ),
      body: ListView.separated(
        itemCount: items.length,
        separatorBuilder: (_, _) => const Divider(indent: 20, endIndent: 20),
        itemBuilder: (_, i) {
          final n = items[i];
          final (icon, fg, bg) = style(n.kind);
          final actionable = n.tripId != null;
          final unread = !n.read && (n.id != null || actionable);
          return InkWell(
            onTap: () {
              if (n.id != null && !n.read) ref.read(serverNotificationsProvider.notifier).markRead(n.id!);
              if (actionable) context.push('/trip/${n.tripId}');
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(width: 44, height: 44, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.medium)), child: Icon(icon, color: fg)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(n.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                    const SizedBox(height: 2),
                    Text(n.body, style: const TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.4)),
                    if (actionable) Padding(padding: const EdgeInsets.only(top: 8), child: Text(context.t(const LText('Review suggestion →', 'Xem đề xuất →')), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700, fontSize: 13.5))),
                  ]),
                ),
                if (unread) Container(width: 9, height: 9, margin: const EdgeInsets.only(top: 6), decoration: const BoxDecoration(color: AppColors.danger, shape: BoxShape.circle)),
              ]),
            ),
          );
        },
      ),
    );
  }
}
