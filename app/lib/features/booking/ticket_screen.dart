import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../data/pois.dart';
import '../../data/repositories.dart';
import '../../shared/format.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/photo.dart';
import '../trip/add_to_trip_sheet.dart';

/// Vé điện tử với mã QR (quét tại cổng). Mã được ký phía máy chủ khi có backend (xem docs F14).
class TicketScreen extends ConsumerWidget {
  const TicketScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticket = ref.watch(walletProvider).tickets.where((t) => t.id == ticketId).firstOrNull;
    if (ticket == null) return Scaffold(appBar: AppBar(), body: const Center(child: Icon(Icons.error_outline_rounded)));
    final poi = poiById(ticket.poiId);
    final locale = Localizations.localeOf(context).toString();

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => context.go('/home')),
        title: Text(context.t(const LText('Your ticket', 'Vé của bạn'))),
      ),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.medium + 4)),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            SizedBox(height: 130, width: double.infinity, child: Photo(poi.image, radius: 0)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Row(children: [
                const Icon(Icons.check_circle_rounded, color: AppColors.teal, size: 20),
                const SizedBox(width: 8),
                Text(context.t(const LText('Booking confirmed', 'Đặt vé thành công')), style: const TextStyle(color: AppColors.teal, fontWeight: FontWeight.w700)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(alignment: Alignment.centerLeft, child: Text(poi.nameFor(context.lang), style: Theme.of(context).textTheme.titleLarge)),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                _Info(context.t(const LText('Date', 'Ngày')), DateFormat.MMMEd(locale).format(ticket.date)),
                _Info(context.t(const LText('Time', 'Giờ')), ticket.slot),
                _Info(context.t(const LText('Guests', 'Khách')), '${ticket.adults}${ticket.children > 0 ? ' + ${ticket.children}' : ''}'),
              ]),
            ),
            const SizedBox(height: 18),
            // đường xé vé
            Row(children: [
              Container(width: 12, height: 24, decoration: const BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.horizontal(right: Radius.circular(12)))),
              const Expanded(child: _Dashes()),
              Container(width: 12, height: 24, decoration: const BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.horizontal(left: Radius.circular(12)))),
            ]),
            const SizedBox(height: 16),
            QrImageView(data: ticket.code, size: 190, eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.ink), dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.ink)),
            const SizedBox(height: 6),
            SelectableText(ticket.code, style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, color: AppColors.muted)),
            const SizedBox(height: 4),
            Text('${context.t(const LText('Total paid', 'Đã thanh toán'))} ${formatVnd(ticket.total)}', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 20),
          ]),
        ),
        const SizedBox(height: 16),
        PrimaryButton(icon: Icons.add_rounded, label: context.t(const LText('Add to my trip', 'Thêm vào chuyến đi')), onPressed: () => showAddToTripSheet(context, poi)),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: () => context.go('/wallet'), child: Text(context.t(const LText('View all tickets', 'Xem tất cả vé')))),
        const SizedBox(height: 12),
        Text(context.t(const LText('Demo ticket: the QR is not valid at the venue.', 'Vé demo: mã QR không có giá trị tại điểm tham quan.')), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      ]),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        ]),
      );
}

class _Dashes extends StatelessWidget {
  const _Dashes();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, c) => Row(children: [for (var i = 0; i < (c.maxWidth / 10).floor(); i++) Expanded(child: Container(height: 1.5, margin: const EdgeInsets.symmetric(horizontal: 2), color: AppColors.line))]),
      );
}
