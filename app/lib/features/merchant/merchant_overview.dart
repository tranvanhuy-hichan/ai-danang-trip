import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/merchant_store.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/reveal.dart';

final merchantOverviewProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) => ref.watch(merchantApiProvider).overview());
final merchantInsightsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) => ref.watch(merchantApiProvider).insights());

/// Tổng quan hiệu quả (F11) nối dữ liệu thật từ `/merchant/overview` và `/merchant/insights`.
class MerchantOverview extends ConsumerWidget {
  const MerchantOverview({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final ov = ref.watch(merchantOverviewProvider);
    final ins = ref.watch(merchantInsightsProvider);

    final data = ov.value ?? const {};
    final verifStatus = data['verification_status'] as String? ?? 'unverified';
    final totals = (data['totals'] as Map?) ?? const {};
    final impressions = (totals['impressions'] as num?)?.toInt() ?? 0;
    final views = (totals['views'] as num?)?.toInt() ?? 0;
    final saves = (totals['saves'] as num?)?.toInt() ?? 0;
    final adds = (totals['adds'] as num?)?.toInt() ?? 0;
    final trend = (data['trend'] as List?)?.cast<Map<String, dynamic>>() ?? const [];

    Widget kpi(String label, int value, IconData icon, Color color, int i) => Reveal(
          index: i,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 18, color: color),
              const Spacer(),
              Text(_k(value), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 24)),
              Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ]),
          ),
        );

    final funnel = [
      (context.t(const LText('Impressions', 'Lượt hiển thị')), impressions),
      (context.t(const LText('Views', 'Lượt xem')), views),
      (context.t(const LText('Saves', 'Lượt lưu')), saves),
      (context.t(const LText('Added to trips', 'Thêm vào lịch trình')), adds),
    ];

    final verified = verifStatus == 'verified';
    final pending = verifStatus == 'pending';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(merchantOverviewProvider);
            ref.invalidate(merchantInsightsProvider);
          },
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
            Transform.translate(
              offset: const Offset(-20, 0),
              child: PageHeader(
                title: '${context.t(const LText('Hello', 'Xin chào'))}, ${auth.displayName ?? ''}',
                subtitle: context.t(const LText('How your places are performing', 'Hiệu quả các địa điểm của bạn')),
              ),
            ),
            const SizedBox(height: 4),
            Reveal(
              child: InkWell(
                onTap: verified ? null : () => context.go('/m/business'),
                borderRadius: BorderRadius.circular(AppRadius.medium),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: verified ? AppColors.tealSoft : (pending ? AppColors.sunSoft : AppColors.accentSoft),
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                  ),
                  child: Row(children: [
                    Icon(
                      verified ? Icons.verified_rounded : (pending ? Icons.hourglass_top_rounded : Icons.verified_user_outlined),
                      color: verified ? AppColors.teal : (pending ? AppColors.sun : AppColors.accent),
                      size: 30,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(
                          verified
                              ? context.t(const LText('Trusted Local badge active', 'Đã có huy hiệu Địa phương uy tín'))
                              : pending
                                  ? context.t(const LText('Verification in review', 'Hồ sơ đang được xét duyệt'))
                                  : context.t(const LText('Verify your business', 'Xác thực doanh nghiệp ngay')),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                        ),
                        Text(
                          verified
                              ? context.t(const LText('Your places can appear in AI suggestions and the feed.', 'Địa điểm của bạn được ưu tiên trong gợi ý AI và bảng tin.'))
                              : pending
                                  ? context.t(const LText('Usually within 48 hours. You will be notified.', 'Thường trong 48 giờ. Bạn sẽ được thông báo.'))
                                  : context.t(const LText('Submit business documents in Business tab to get the Trusted Local badge.', 'Nộp hồ sơ tại tab Kinh doanh để nhận huy hiệu Địa phương uy tín.')),
                          style: const TextStyle(fontSize: 13, height: 1.35),
                        ),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(context.t(const LText('Last 30 days', '30 ngày qua')), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 112),
              children: [
                kpi(context.t(const LText('Impressions', 'Lượt hiển thị')), impressions, Icons.visibility_outlined, AppColors.accent, 1),
                kpi(context.t(const LText('Views', 'Lượt xem')), views, Icons.touch_app_outlined, AppColors.indigo, 2),
                kpi(context.t(const LText('Saves', 'Lượt lưu')), saves, Icons.favorite_border_rounded, AppColors.danger, 3),
                kpi(context.t(const LText('Added to trips', 'Thêm vào lịch trình')), adds, Icons.luggage_outlined, AppColors.teal, 4),
              ],
            ),
            if (trend.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text(context.t(const LText('Daily activity', 'Hoạt động theo ngày')), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              SizedBox(height: 120, child: CustomPaint(size: Size.infinite, painter: _TrendPainter(trend))),
            ],
            const SizedBox(height: 22),
            Text(context.t(const LText('Conversion funnel', 'Phễu chuyển đổi')), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            for (var i = 0; i < funnel.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Expanded(child: Text(funnel[i].$1, style: const TextStyle(fontWeight: FontWeight.w600))), Text(_k(funnel[i].$2), style: const TextStyle(fontWeight: FontWeight.w700))]),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: impressions == 0 ? 0 : (funnel[i].$2 / impressions).clamp(0.02, 1).toDouble(),
                      minHeight: 8,
                      backgroundColor: AppColors.line,
                      color: Color.lerp(AppColors.accent, AppColors.teal, i / 3),
                    ),
                  ),
                ]),
              ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(AppRadius.medium)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [const Icon(Icons.auto_awesome_rounded, color: AppColors.accent, size: 20), const SizedBox(width: 8), Expanded(child: Text(context.t(const LText('AI tips to get more visits', 'Gợi ý của AI để có thêm lượt ghé')), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)))]),
                const SizedBox(height: 10),
                for (final item in ins.value ?? const [])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Padding(padding: EdgeInsets.only(top: 3), child: Icon(Icons.check_circle_outline_rounded, size: 16, color: AppColors.accent)),
                      const SizedBox(width: 10),
                      Expanded(child: Text('${item['tip'] ?? ''}', style: const TextStyle(fontSize: 13.5, height: 1.4))),
                    ]),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

String _k(int v) => v >= 1000 ? '${(v / 1000).toStringAsFixed(v >= 10000 ? 1 : 2)}k' : '$v';

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.trend);
  final List<Map<String, dynamic>> trend;

  @override
  void paint(Canvas canvas, Size size) {
    if (trend.isEmpty) return;
    final vals = [for (final r in trend) ((r['views'] as num?)?.toDouble() ?? 0) + ((r['saves'] as num?)?.toDouble() ?? 0)];
    final maxV = vals.fold<double>(1, (a, b) => a > b ? a : b);
    final pts = <Offset>[
      for (var i = 0; i < vals.length; i++)
        Offset(vals.length == 1 ? size.width / 2 : size.width * i / (vals.length - 1), size.height * (1 - (vals[i] / maxV).clamp(0.05, 0.95))),
    ];
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeCap = StrokeCap.round..color = AppColors.accent);
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) => old.trend != trend;
}
