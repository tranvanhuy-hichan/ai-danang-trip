import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/merchant_store.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/reveal.dart';

/// Tổng quan hiệu quả (F11): phễu hiển thị → xem → lưu → thêm vào lịch trình, xu hướng và gợi ý cải thiện từ AI.
/// Số liệu là DỮ LIỆU MẪU; thật: `GET /merchant/pois/{id}/stats`.
class MerchantOverview extends ConsumerWidget {
  const MerchantOverview({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final places = ref.watch(merchantPlacesProvider);
    final approved = places.where((p) => p.status == PlaceStatus.approved).toList();
    final views = approved.fold(0, (a, p) => a + p.views);
    final saves = approved.fold(0, (a, p) => a + p.saves);
    final adds = approved.fold(0, (a, p) => a + p.adds);
    final impressions = (views * 5.4).round();
    final verified = approved.isNotEmpty;

    Widget kpi(String label, int value, String delta, IconData icon, Color color, int i) => Reveal(
          index: i,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Icon(icon, size: 18, color: color), const Spacer(), Text(delta, style: const TextStyle(color: AppColors.teal, fontWeight: FontWeight.w700, fontSize: 12.5))]),
              const SizedBox(height: 10),
              TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: value.toDouble()), duration: const Duration(milliseconds: 900), curve: Curves.easeOutCubic, builder: (_, v, _) => Text(_k(v.round()), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 24))),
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

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
          Transform.translate(offset: const Offset(-20, 0), child: PageHeader(title: '${context.t(const LText('Hello', 'Xin chào'))}, ${auth.displayName ?? ''}', subtitle: context.t(const LText('How your places are performing', 'Hiệu quả các địa điểm của bạn')))),
          const SizedBox(height: 4),
          Reveal(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: verified ? AppColors.tealSoft : AppColors.sunSoft, borderRadius: BorderRadius.circular(AppRadius.medium)),
              child: Row(children: [
                Icon(verified ? Icons.verified_rounded : Icons.hourglass_top_rounded, color: verified ? AppColors.teal : AppColors.sun, size: 30),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(verified ? context.t(const LText('Trusted Local badge active', 'Đã có huy hiệu Địa phương uy tín')) : context.t(const LText('Verification in review', 'Hồ sơ đang được xét duyệt')), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                    Text(verified ? context.t(const LText('Your places can appear in AI suggestions and the feed.', 'Địa điểm của bạn có thể xuất hiện trong gợi ý của AI và bảng tin.')) : context.t(const LText('Usually within 48 hours. You will be notified.', 'Thường trong 48 giờ. Bạn sẽ được thông báo.')), style: const TextStyle(fontSize: 13, height: 1.35)),
                  ]),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 18),
          Row(children: [Text(context.t(const LText('Last 30 days', '30 ngày qua')), style: Theme.of(context).textTheme.titleLarge)]),
          const SizedBox(height: 12),
          GridView(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 132), children: [
            kpi(context.t(const LText('Impressions', 'Lượt hiển thị')), impressions, '▲ 12%', Icons.visibility_outlined, AppColors.accent, 1),
            kpi(context.t(const LText('Views', 'Lượt xem')), views, '▲ 5%', Icons.touch_app_outlined, AppColors.indigo, 2),
            kpi(context.t(const LText('Saves', 'Lượt lưu')), saves, '▲ 18%', Icons.favorite_border_rounded, AppColors.danger, 3),
            kpi(context.t(const LText('Added to trips', 'Thêm vào lịch trình')), adds, '▲ 22%', Icons.luggage_outlined, AppColors.teal, 4),
          ]),
          const SizedBox(height: 22),
          Reveal(index: 5, child: Text(context.t(const LText('Trend', 'Xu hướng')), style: Theme.of(context).textTheme.titleLarge)),
          const SizedBox(height: 10),
          Reveal(index: 5, child: SizedBox(height: 120, child: CustomPaint(size: Size.infinite, painter: _LinePainter(views == 0 ? 1 : views)))),
          const SizedBox(height: 22),
          Reveal(index: 6, child: Text(context.t(const LText('How travellers find you', 'Du khách tìm thấy bạn thế nào')), style: Theme.of(context).textTheme.titleLarge)),
          const SizedBox(height: 12),
          for (var i = 0; i < funnel.length; i++)
            Reveal(
              index: 6 + i,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Expanded(child: Text(funnel[i].$1, style: const TextStyle(fontWeight: FontWeight.w600))), Text(_k(funnel[i].$2), style: const TextStyle(fontWeight: FontWeight.w700))]),
                  const SizedBox(height: 5),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: impressions == 0 ? 0 : (funnel[i].$2 / impressions).clamp(0.02, 1).toDouble()),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(value: v, minHeight: 8, backgroundColor: AppColors.line, color: Color.lerp(AppColors.accent, AppColors.teal, i / 3))),
                  ),
                ]),
              ),
            ),
          const SizedBox(height: 14),
          Reveal(
            index: 10,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(AppRadius.medium)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [const Icon(Icons.auto_awesome_rounded, color: AppColors.accent, size: 20), const SizedBox(width: 8), Expanded(child: Text(context.t(const LText('AI tips to get more visits', 'Gợi ý của AI để có thêm lượt ghé')), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)))]),
                const SizedBox(height: 10),
                for (final tip in const [
                  LText('Add 3+ photos of your dishes — places with photos get about 30% more saves.', 'Thêm từ 3 ảnh món ăn trở lên — địa điểm có ảnh được lưu nhiều hơn khoảng 30%.'),
                  LText('Add your Sunday opening hours; travellers on weekends see you as closed.', 'Bổ sung giờ mở cửa Chủ nhật; khách cuối tuần đang thấy bạn đóng cửa.'),
                  LText('Mark kid chairs and stroller access — families are your fastest-growing group.', 'Đánh dấu ghế trẻ em và lối xe đẩy — nhóm gia đình đang tăng nhanh nhất.'),
                ])
                  Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Padding(padding: EdgeInsets.only(top: 3), child: Icon(Icons.check_circle_outline_rounded, size: 16, color: AppColors.accent)), const SizedBox(width: 10), Expanded(child: Text(context.t(tip), style: const TextStyle(fontSize: 13.5, height: 1.4)))])),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Text(context.t(const LText('Sample data for demonstration.', 'Số liệu mẫu để minh hoạ.')), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ]),
      ),
    );
  }
}

String _k(int v) => v >= 1000 ? '${(v / 1000).toStringAsFixed(v >= 10000 ? 1 : 2)}k' : '$v';

class _LinePainter extends CustomPainter {
  _LinePainter(this.seed);
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    final pts = <Offset>[];
    var v = 0.35;
    for (var i = 0; i < 30; i++) {
      v = (v + (r.nextDouble() - 0.38) * 0.14).clamp(0.12, 0.95);
      pts.add(Offset(size.width * i / 29, size.height * (1 - v)));
    }
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final c = Offset((pts[i - 1].dx + pts[i].dx) / 2, 0);
      path.cubicTo(c.dx, pts[i - 1].dy, c.dx, pts[i].dy, pts[i].dx, pts[i].dy);
    }
    final area = Path.from(path)..lineTo(size.width, size.height)..lineTo(0, size.height)..close();
    canvas.drawPath(area, Paint()..color = AppColors.accent.withValues(alpha: 0.08));
    canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeCap = StrokeCap.round..color = AppColors.accent);
    final grid = Paint()..color = AppColors.line;
    for (var i = 1; i < 4; i++) {
      canvas.drawLine(Offset(0, size.height * i / 4), Offset(size.width, size.height * i / 4), grid);
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) => old.seed != seed;
}
