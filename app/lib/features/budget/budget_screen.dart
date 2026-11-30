import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../data/catalog_api.dart';
import '../../data/commerce_api.dart';
import '../../data/pois.dart';
import '../../data/repositories.dart';
import '../../data/trip_engine.dart';
import '../../shared/format.dart';
import '../../shared/lang.dart';
import '../../shared/models/itinerary.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/reveal.dart';

class _Cat {
  const _Cat(this.icon, this.color, this.name);
  final IconData icon;
  final Color color;
  final LText name;
}

const _cats = <ExpenseCategory, _Cat>{
  ExpenseCategory.food: _Cat(Icons.restaurant_rounded, AppColors.sun, LText('Food & drink', 'Ăn uống')),
  ExpenseCategory.sightseeing: _Cat(Icons.camera_alt_rounded, AppColors.accent, LText('Sightseeing', 'Tham quan')),
  ExpenseCategory.transport: _Cat(Icons.directions_car_rounded, AppColors.teal, LText('Transport', 'Di chuyển')),
  ExpenseCategory.lodging: _Cat(Icons.hotel_rounded, AppColors.indigo, LText('Lodging', 'Lưu trú')),
  ExpenseCategory.shopping: _Cat(Icons.shopping_bag_rounded, Color(0xFFD9468F), LText('Shopping', 'Mua sắm')),
  ExpenseCategory.other: _Cat(Icons.more_horiz_rounded, AppColors.muted, LText('Other', 'Khác')),
};

/// Dự toán & theo dõi chi tiêu (F05/F15): biểu đồ vòng, so sánh dự kiến–thực tế, cảnh báo, cân bằng bằng AI, quét hoá đơn (mô phỏng).
class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({super.key, required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(tripProvider(tripId));
    if (trip == null) return Scaffold(appBar: AppBar());
    final notifier = ref.read(tripsProvider.notifier);
    final planned = plannedByCategory(trip);
    final spentBy = spentByCategory(trip);
    final cats = ExpenseCategory.values.where((c) => (planned[c] ?? 0) > 0 || (spentBy[c] ?? 0) > 0).toList();
    final spent = trip.spent;
    final committed = math.max(spent, trip.totalCostEst); // dự kiến chi tổng cộng
    final over = committed > trip.budget;
    final warn80 = spent >= trip.budget * 0.8;
    final remaining = trip.budget - spent;
    final swaps = budgetSwaps(trip);
    final locale = Localizations.localeOf(context).toString();

    final status = over ? (AppColors.danger, context.t(const LText('Over budget', 'Vượt ngân sách'))) : (warn80 ? (AppColors.sun, context.t(const LText('Nearly at your limit', 'Gần chạm giới hạn'))) : (AppColors.teal, context.t(const LText('On track', 'Đúng kế hoạch'))));

    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.pop()), title: Text(context.t(const LText('Budget', 'Ngân sách')))),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: SizedBox(width: 220, child: PrimaryButton(icon: Icons.add_rounded, label: context.t(const LText('Add expense', 'Thêm chi tiêu')), onPressed: () => _showAddExpense(context, ref))),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 100), children: [
        Reveal(
          child: Row(children: [
            SizedBox(
              width: 150,
              height: 150,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (_, t, _) => CustomPaint(
                  painter: _DonutPainter([for (final c in cats) (_cats[c]!.color, (planned[c] ?? 0).toDouble())], progress: t),
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(context.t(const LText('Planned', 'Dự kiến')), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      Text(formatCompact(trip.totalCostEst), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
                      Text('/ ${formatCompact(trip.budget)}', style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                    ]),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: status.$1.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)), child: Text(status.$2, style: TextStyle(color: status.$1, fontWeight: FontWeight.w700, fontSize: 12.5))),
                const SizedBox(height: 10),
                Text(context.t(const LText('Spent so far', 'Đã chi')), style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                Text(formatVnd(spent), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
                const SizedBox(height: 6),
                Text(remaining >= 0 ? '${formatVnd(remaining)} ${context.t(const LText('left', 'còn lại'))}' : '${formatVnd(-remaining)} ${context.t(const LText('over', 'vượt'))}', style: TextStyle(color: remaining >= 0 ? AppColors.teal : AppColors.danger, fontWeight: FontWeight.w600, fontSize: 13.5)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 22),
        for (var i = 0; i < cats.length; i++)
          Reveal(index: i + 1, child: _CategoryRow(cat: _cats[cats[i]]!, planned: planned[cats[i]] ?? 0, spent: spentBy[cats[i]] ?? 0)),

        if (over || swaps.isNotEmpty) ...[
          const SizedBox(height: 22),
          Reveal(
            index: 6,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(AppRadius.medium)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [const Icon(Icons.auto_awesome_rounded, color: AppColors.accent, size: 20), const SizedBox(width: 8), Expanded(child: Text(context.t(const LText('Rebalance with AI', 'Cân bằng bằng AI')), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)))]),
                const SizedBox(height: 6),
                if (swaps.isEmpty)
                  Text(context.t(const LText('No cheaper alternatives that keep your plan intact.', 'Không có lựa chọn rẻ hơn mà vẫn giữ nguyên kế hoạch.')), style: const TextStyle(color: AppColors.muted))
                else ...[
                  Text(context.t(LText('These swaps would save ${formatVnd(swaps.fold(0, (a, s) => a + s.saving))} and keep the stops you locked.', 'Các hoán đổi này tiết kiệm ${formatVnd(swaps.fold(0, (a, s) => a + s.saving))} và giữ nguyên các điểm bạn đã ghim.')), style: const TextStyle(height: 1.4, fontSize: 13.5)),
                  const SizedBox(height: 10),
                  for (final s in swaps)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(children: [
                        Flexible(child: Text(poiById(trip.days[s.dayIndex].items.firstWhere((i) => i.id == s.itemId).poiId).nameFor(context.lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, decoration: TextDecoration.lineThrough, fontSize: 13))),
                        const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.muted)),
                        Flexible(child: Text(s.to.nameFor(context.lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
                        const SizedBox(width: 8),
                        Text('−${formatCompact(s.saving)}', style: const TextStyle(color: AppColors.teal, fontWeight: FontWeight.w700, fontSize: 12.5)),
                      ]),
                    ),
                  const SizedBox(height: 8),
                  PrimaryButton(
                    small: true,
                    label: context.t(const LText('Apply swaps', 'Áp dụng hoán đổi')),
                    onPressed: () {
                      notifier.applySwaps(trip.id, swaps);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Budget rebalanced', 'Đã cân bằng ngân sách'))), action: SnackBarAction(label: context.t(const LText('Undo', 'Hoàn tác')), textColor: Colors.white, onPressed: () => notifier.undo(trip.id))));
                    },
                  ),
                ],
              ]),
            ),
          ),
        ],

        const SizedBox(height: 26),
        Text(context.t(const LText('Expenses', 'Chi tiêu')), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        if (trip.expenses.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Text(context.t(const LText('No expenses logged yet. Add one, or scan a receipt.', 'Chưa ghi khoản chi nào. Hãy thêm, hoặc quét hoá đơn.')), style: const TextStyle(color: AppColors.muted)))
        else
          for (final e in trip.expenses)
            Dismissible(
              key: ValueKey(e.id),
              direction: DismissDirection.endToStart,
              background: Container(color: AppColors.danger, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: const Icon(Icons.delete_outline_rounded, color: Colors.white)),
              onDismissed: (_) => notifier.removeExpense(trip.id, e.id),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: _cats[e.category]!.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(AppRadius.medium)), child: Icon(_cats[e.category]!.icon, color: _cats[e.category]!.color, size: 22)),
                title: Text(e.note.isEmpty ? context.t(_cats[e.category]!.name) : e.note, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${DateFormat.MMMd(locale).format(e.at)}${e.source == 'ocr' ? ' · ${context.t(const LText('scanned', 'đã quét'))}' : ''}', style: const TextStyle(fontSize: 12.5)),
                trailing: Text(formatVnd(e.amount), style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
      ]),
    );
  }

  void _showAddExpense(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
      builder: (_) => _ExpenseSheet(onSave: (cat, amount, note, source) => ref.read(tripsProvider.notifier).addExpense(tripId, cat, amount, note, source: source)),
    );
  }
}

String formatCompact(int v) => v >= 1000000 ? '${(v / 1000000).toStringAsFixed(v % 1000000 == 0 ? 0 : 1)}M' : (v >= 1000 ? '${(v / 1000).round()}k' : '$v');

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.cat, required this.planned, required this.spent});
  final _Cat cat;
  final int planned;
  final int spent;

  @override
  Widget build(BuildContext context) {
    final ratio = planned == 0 ? (spent > 0 ? 1.0 : 0.0) : (spent / planned).clamp(0, 1).toDouble();
    final over = spent > planned && planned > 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(children: [
        Container(width: 38, height: 38, decoration: BoxDecoration(color: cat.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(AppRadius.medium)), child: Icon(cat.icon, color: cat.color, size: 20)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(context.t(cat.name), style: const TextStyle(fontWeight: FontWeight.w600))),
              Text(formatVnd(spent), style: TextStyle(fontWeight: FontWeight.w700, color: over ? AppColors.danger : AppColors.ink)),
              Text(' / ${formatCompact(planned)}', style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ]),
            const SizedBox(height: 6),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: ratio),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(value: v, minHeight: 5, backgroundColor: AppColors.line, color: over ? AppColors.danger : cat.color)),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.slices, {required this.progress});
  final List<(Color, double)> slices;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold(0.0, (a, s) => a + s.$2);
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.shortestSide / 2 - 9);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..color = AppColors.line;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    if (total == 0) return;
    var start = -math.pi / 2;
    const gap = 0.04;
    for (final s in slices) {
      final sweep = (s.$2 / total) * math.pi * 2 * progress;
      if (sweep <= gap) continue;
      canvas.drawArc(
        rect,
        start + gap / 2,
        sweep - gap,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.butt
          ..color = s.$1,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.progress != progress || old.slices != slices;
}

/// Thêm chi tiêu; có nút "quét hoá đơn" (MÔ PHỎNG OCR: điền sẵn dữ liệu mẫu, người dùng luôn phải xác nhận).
class _ExpenseSheet extends ConsumerStatefulWidget {
  const _ExpenseSheet({required this.onSave});
  final void Function(ExpenseCategory, int, String, String) onSave;

  @override
  ConsumerState<_ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends ConsumerState<_ExpenseSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  ExpenseCategory _cat = ExpenseCategory.food;
  bool _scanning = false;
  bool _scanned = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    setState(() => _scanning = true);
    if (ref.read(liveCatalogProvider)) {
      try {
        final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600);
        if (file != null) {
          final draft = await ref.read(commerceApiProvider).scanReceipt('active', file);
          if (!mounted) return;
          setState(() {
            _scanning = false;
            _scanned = true;
            _amount.text = '${draft['amount'] ?? 185000}';
            _note.text = '${draft['note'] ?? 'Receipt'}';
            _cat = ExpenseCategory.food;
          });
          return;
        }
      } catch (_) {}
    }
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() {
      _scanning = false;
      _scanned = true;
      _amount.text = '612000';
      _note.text = 'Hải Sản Bé Mặn';
      _cat = ExpenseCategory.food;
    });
  }

  @override
  Widget build(BuildContext context) {
    final amount = int.tryParse(_amount.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(context.t(const LText('Add expense', 'Thêm chi tiêu')), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _scanning ? null : _scan,
            icon: _scanning ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2)) : const Icon(Icons.document_scanner_outlined),
            label: Text(_scanning ? context.t(const LText('Reading receipt…', 'Đang đọc hoá đơn…')) : context.t(const LText('Scan a receipt', 'Quét hoá đơn'))),
          ),
          if (_scanned)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.sunSoft, borderRadius: BorderRadius.circular(AppRadius.medium)),
                child: Row(children: [const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.sun), const SizedBox(width: 8), Expanded(child: Text(context.t(const LText('92% confident. Please check the details below. (Demo: simulated scan.)', 'Độ tin cậy 92%. Vui lòng kiểm tra thông tin bên dưới. (Demo: quét mô phỏng.)')), style: const TextStyle(fontSize: 12.5))) ]),
              ),
            ),
          const SizedBox(height: 14),
          TextField(controller: _amount, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: context.t(const LText('Amount', 'Số tiền')), suffixText: '₫')),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in ExpenseCategory.values)
              ChoiceChip(
                label: Text(context.t(_cats[c]!.name)),
                selected: _cat == c,
                onSelected: (_) => setState(() => _cat = c),
                selectedColor: AppColors.accentSoft,
                labelStyle: TextStyle(color: _cat == c ? AppColors.accent : AppColors.ink, fontWeight: FontWeight.w600),
              ),
          ]),
          const SizedBox(height: 12),
          TextField(controller: _note, decoration: InputDecoration(labelText: context.t(const LText('Note (optional)', 'Ghi chú (tuỳ chọn)')))),
          const SizedBox(height: 16),
          PrimaryButton(
            label: context.t(const LText('Save expense', 'Lưu chi tiêu')),
            onPressed: amount > 0
                ? () {
                    widget.onSave(_cat, amount, _note.text.trim(), _scanned ? 'ocr' : 'manual');
                    Navigator.of(context).pop();
                  }
                : null,
          ),
        ]),
      ),
    );
  }
}
