import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/admin_api.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/page_header.dart';

final adminStatsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) => ref.watch(adminApiProvider).stats());

class AdminOverviewScreen extends ConsumerWidget {
  const AdminOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final stats = ref.watch(adminStatsProvider);

    Widget card(String label, dynamic val, IconData icon, Color color) => Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 20, color: color),
            const Spacer(),
            Text('${val ?? 0}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
            Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12.5), maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(adminStatsProvider),
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
            Transform.translate(
              offset: const Offset(-20, 0),
              child: PageHeader(
                title: context.t(const LText('Admin Portal', 'Cổng Quản trị')),
                subtitle: '${auth.displayName ?? auth.email ?? 'Admin'} · ${auth.user?.role ?? ''}',
              ),
            ),
            const SizedBox(height: 10),
            stats.when(
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())),
              error: (_, _) => Center(child: Text(context.t(const LText('Could not load stats', 'Không tải được thống kê')))),
              data: (s) => GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 112),
                children: [
                  card(context.t(const LText('Pending POIs', 'POI chờ duyệt')), s['pois_pending'], Icons.storefront_outlined, AppColors.sun),
                  card(context.t(const LText('Verifications', 'Hồ sơ đối tác')), s['verifications_pending'], Icons.verified_outlined, AppColors.accent),
                  card(context.t(const LText('Open reports', 'Báo cáo mở')), s['reports_open'], Icons.flag_outlined, AppColors.danger),
                  card(context.t(const LText('Pending campaigns', 'Chiến dịch chờ')), s['campaigns_pending'], Icons.campaign_outlined, AppColors.indigo),
                  card(context.t(const LText('Approved POIs', 'POI đang chạy')), s['pois_approved'], Icons.check_circle_outline, AppColors.teal),
                  card(context.t(const LText('Total users', 'Người dùng')), s['users_total'], Icons.people_outline, AppColors.accent),
                  card(context.t(const LText('Merchants', 'Đối tác')), s['merchants_total'], Icons.business_outlined, AppColors.indigo),
                  card(context.t(const LText('Trips created', 'Chuyến đi')), s['trips_total'], Icons.luggage_outlined, AppColors.teal),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
