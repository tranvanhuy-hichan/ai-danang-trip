import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../data/pois.dart';
import '../../data/repositories.dart';
import '../../shared/format.dart';
import '../../shared/lang.dart';
import '../../shared/models/poi.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/photo.dart';

/// Số chỗ còn lại (mẫu, ổn định theo ngày/giờ). Khi có backend: GET /pois/{id}/availability.
int seatsLeft(Poi poi, DateTime date, int slotIndex) {
  final cap = poi.ticket!.capacity;
  final used = (date.day * 17 + slotIndex * 29 + poi.id.length * 7) % (cap + 6);
  return (cap - used).clamp(0, cap);
}

/// Đặt vé online (F14): chọn ngày → giờ → số vé → thanh toán (giả lập) → vé QR.
class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key, required this.poiId});
  final String poiId;

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  late final Poi poi = poiById(widget.poiId);
  late final DateTime today = DateTime.now();
  late DateTime _date = DateTime(today.year, today.month, today.day).add(const Duration(days: 1));
  int _slot = 0;
  int _adults = 2;
  int _children = 0;

  int get _total => _adults * poi.ticket!.adult + _children * poi.ticket!.child;

  @override
  Widget build(BuildContext context) {
    final t = poi.ticket!;
    final locale = Localizations.localeOf(context).toString();
    final left = seatsLeft(poi, _date, _slot);
    final guests = _adults + _children;
    final canBook = left >= guests && guests > 0;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.pop()),
        title: Text(context.t(const LText('Book ticket', 'Đặt vé'))),
        bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider()),
      ),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Row(children: [
          SizedBox(width: 72, height: 72, child: Photo(poi.image)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(poi.nameFor(context.lang), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
              Text(poi.area, style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 2),
              Text(context.t(const LText('Free cancellation up to 24 h before', 'Huỷ miễn phí trước 24 giờ')), style: const TextStyle(color: AppColors.teal, fontSize: 12.5, fontWeight: FontWeight.w600)),
            ]),
          ),
        ]),
        const SizedBox(height: 26),
        Text(context.t(const LText('Choose a date', 'Chọn ngày')), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        SizedBox(
          height: 78,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 14,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final d = DateTime(today.year, today.month, today.day).add(Duration(days: i + 1));
              final on = d == _date;
              return GestureDetector(
                onTap: () => setState(() => _date = d),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 62,
                  decoration: BoxDecoration(color: on ? AppColors.accent : Colors.white, border: Border.all(color: on ? AppColors.accent : AppColors.line), borderRadius: BorderRadius.circular(AppRadius.medium)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(DateFormat.E(locale).format(d), style: TextStyle(fontSize: 12.5, color: on ? Colors.white : AppColors.muted)),
                    const SizedBox(height: 2),
                    Text('${d.day}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: on ? Colors.white : AppColors.ink)),
                    Text(DateFormat.MMM(locale).format(d), style: TextStyle(fontSize: 11.5, color: on ? Colors.white : AppColors.muted)),
                  ]),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
        Text(context.t(const LText('Choose a time', 'Chọn giờ')), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < t.slots.length; i++)
            Builder(builder: (_) {
              final seats = seatsLeft(poi, _date, i);
              final on = i == _slot && seats > 0;
              final sold = seats == 0;
              return GestureDetector(
                onTap: sold ? null : () => setState(() => _slot = i),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    color: on ? AppColors.accentSoft : (sold ? AppColors.surface : Colors.white),
                    border: Border.all(color: on ? AppColors.accent : AppColors.line, width: on ? 1.6 : 1),
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                  ),
                  child: Column(children: [
                    Text(t.slots[i], style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: sold ? AppColors.muted : (on ? AppColors.accent : AppColors.ink), decoration: sold ? TextDecoration.lineThrough : null)),
                    Text(sold ? context.t(const LText('Sold out', 'Hết vé')) : (seats <= 8 ? context.t(LText('Only $seats left', 'Còn $seats chỗ')) : context.t(LText('$seats left', 'Còn $seats'))),
                        style: TextStyle(fontSize: 11.5, color: sold ? AppColors.danger : (seats <= 8 ? AppColors.sun : AppColors.muted), fontWeight: FontWeight.w600)),
                  ]),
                ),
              );
            }),
        ]),
        const SizedBox(height: 24),
        Text(context.t(const LText('Tickets', 'Số vé')), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        _Qty(label: context.t(const LText('Adult', 'Người lớn')), price: formatVnd(t.adult), value: _adults, min: 0, onChanged: (v) => setState(() => _adults = v)),
        const Divider(),
        _Qty(label: context.t(const LText('Child', 'Trẻ em')), price: t.child == 0 ? context.t(const LText('Free', 'Miễn phí')) : formatVnd(t.child), value: _children, onChanged: (v) => setState(() => _children = v)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.medium)),
          child: Column(children: [
            if (_adults > 0) _line('${context.t(const LText('Adult', 'Người lớn'))} × $_adults', formatVnd(_adults * t.adult)),
            if (_children > 0) _line('${context.t(const LText('Child', 'Trẻ em'))} × $_children', t.child == 0 ? context.t(const LText('Free', 'Miễn phí')) : formatVnd(_children * t.child)),
            const Divider(height: 20),
            _line(context.t(const LText('Total', 'Tổng cộng')), formatVnd(_total), bold: true),
          ]),
        ),
        if (guests > left && left > 0)
          Padding(padding: const EdgeInsets.only(top: 10), child: Text(context.t(LText('Only $left seats left for this time.', 'Khung giờ này chỉ còn $left chỗ.')), style: const TextStyle(color: AppColors.danger, fontSize: 13))),
      ]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.line))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: PrimaryButton(label: '${context.t(const LText('Continue to payment', 'Tiếp tục thanh toán'))} · ${formatVnd(_total)}', onPressed: canBook ? _pay : null),
          ),
        ),
      ),
    );
  }

  Widget _line(String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [Expanded(child: Text(a, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w400, fontSize: bold ? 16 : 14.5))), Text(b, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500, fontSize: bold ? 16 : 14.5))]),
      );

  Future<void> _pay() async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
      builder: (_) => _PaymentSheet(total: _total),
    );
    if (ok != true || !mounted) return;
    final ticket = ref.read(walletProvider.notifier).buyTicket(poiId: poi.id, date: _date, slot: poi.ticket!.slots[_slot], adults: _adults, children: _children, total: _total);
    context.pushReplacement('/ticket/${ticket.id}');
  }
}

class _Qty extends StatelessWidget {
  const _Qty({required this.label, required this.price, required this.value, required this.onChanged, this.min = 0});
  final String label;
  final String price;
  final int value;
  final int min;
  final ValueChanged<int> onChanged;

  Widget _btn(IconData icon, VoidCallback? onTap) => InkResponse(
        onTap: onTap,
        radius: 24,
        child: Container(width: 36, height: 36, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: onTap == null ? AppColors.line : AppColors.accent)), child: Icon(icon, size: 20, color: onTap == null ? AppColors.line : AppColors.accent)),
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)), Text(price, style: const TextStyle(color: AppColors.muted, fontSize: 13))])),
          _btn(Icons.remove_rounded, value > min ? () => onChanged(value - 1) : null),
          SizedBox(width: 44, child: Text('$value', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17))),
          _btn(Icons.add_rounded, value < 10 ? () => onChanged(value + 1) : null),
        ]),
      );
}

/// Thanh toán GIẢ LẬP (không trừ tiền, không lưu thẻ). Thật: cổng thanh toán + webhook (xem docs F14).
class _PaymentSheet extends StatefulWidget {
  const _PaymentSheet({required this.total});
  final int total;

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  int _method = 0;
  bool _busy = false;

  static const _methods = [
    (Icons.credit_card_rounded, LText('Credit / debit card', 'Thẻ tín dụng / ghi nợ')),
    (Icons.account_balance_wallet_rounded, LText('MoMo wallet', 'Ví MoMo')),
    (Icons.qr_code_2_rounded, LText('VNPay QR', 'VNPay QR')),
  ];

  Future<void> _submit() async {
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 1700));
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.t(const LText('Payment', 'Thanh toán')), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          for (var i = 0; i < _methods.length; i++)
            GestureDetector(
              onTap: _busy ? null : () => setState(() => _method = i),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: i == _method ? AppColors.accentSoft : Colors.white, border: Border.all(color: i == _method ? AppColors.accent : AppColors.line, width: i == _method ? 1.6 : 1), borderRadius: BorderRadius.circular(AppRadius.medium)),
                child: Row(children: [
                  Icon(_methods[i].$1, color: AppColors.accent),
                  const SizedBox(width: 14),
                  Expanded(child: Text(context.t(_methods[i].$2), style: const TextStyle(fontWeight: FontWeight.w600))),
                  Icon(i == _method ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: i == _method ? AppColors.accent : AppColors.muted),
                ]),
              ),
            ),
          const SizedBox(height: 4),
          Text(context.t(const LText('Demo: no real payment is made and no card data is stored.', 'Demo: không có giao dịch thật và không lưu dữ liệu thẻ.')), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 14),
          PrimaryButton(label: '${context.t(const LText('Pay', 'Thanh toán'))} ${formatVnd(widget.total)}', loading: _busy, onPressed: _submit),
        ]),
      );
}
