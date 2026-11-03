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
import '../../shared/widgets/photo.dart';

/// Ví: vé đã mua + voucher đã nhận.
class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider);
    final locale = Localizations.localeOf(context).toString();

    Widget empty(IconData icon, String text) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 52, color: AppColors.muted), const SizedBox(height: 12), Text(text, style: const TextStyle(color: AppColors.muted, fontSize: 16))]));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.canPop() ? context.pop() : context.go('/me')),
          title: Text(context.t(const LText('Wallet', 'Ví của tôi'))),
          bottom: TabBar(tabs: [Tab(text: '${context.t(const LText('Tickets', 'Vé'))} (${wallet.tickets.length})'), Tab(text: 'Vouchers (${wallet.vouchers.length})')]),
        ),
        body: TabBarView(children: [
          wallet.tickets.isEmpty
              ? empty(Icons.confirmation_number_outlined, context.t(const LText('No tickets yet', 'Chưa có vé nào')))
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: wallet.tickets.length,
                  separatorBuilder: (_, _) => const Divider(indent: 20, endIndent: 20),
                  itemBuilder: (_, i) {
                    final t = wallet.tickets[i];
                    final poi = poiById(t.poiId);
                    return InkWell(
                      onTap: () => context.push('/ticket/${t.id}'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        child: Row(children: [
                          SizedBox(width: 76, height: 76, child: Photo(poi.image)),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(poi.nameFor(context.lang), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                              const SizedBox(height: 2),
                              Text('${DateFormat.MMMEd(locale).format(t.date)} · ${t.slot}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                              Text('${t.adults}${t.children > 0 ? ' + ${t.children}' : ''} · ${formatVnd(t.total)}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            ]),
                          ),
                          const Icon(Icons.qr_code_2_rounded, color: AppColors.accent),
                        ]),
                      ),
                    );
                  },
                ),
          wallet.vouchers.isEmpty
              ? empty(Icons.local_offer_outlined, context.t(const LText('No vouchers yet', 'Chưa có voucher nào')))
              : ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: wallet.vouchers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final v = wallet.vouchers[i];
                    final poi = poiById(v.poiId);
                    return GestureDetector(
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (_) => AlertDialog(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.medium)),
                          title: Text(context.t(poi.voucher!.title)),
                          content: Column(mainAxisSize: MainAxisSize.min, children: [QrImageView(data: v.code, size: 200), SelectableText(v.code, style: const TextStyle(fontFamily: 'monospace')), const SizedBox(height: 6), Text(context.t(const LText('Show this at the counter.', 'Xuất trình tại quầy.')), style: const TextStyle(color: AppColors.muted))]),
                          actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(AppRadius.medium), border: Border.all(color: AppColors.accent.withValues(alpha: 0.3))),
                        child: Row(children: [
                          const Icon(Icons.local_offer_rounded, color: AppColors.accent, size: 28),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(context.t(poi.voucher!.title), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                              Text(poi.nameFor(context.lang), style: const TextStyle(color: AppColors.muted)),
                              Text('${v.code} · ${context.t(const LText('expires', 'hết hạn'))} ${DateFormat.yMMMd(locale).format(v.expires)}', style: const TextStyle(fontSize: 12.5)),
                            ]),
                          ),
                          const Icon(Icons.qr_code_2_rounded, color: AppColors.accent),
                        ]),
                      ),
                    );
                  },
                ),
        ]),
      ),
    );
  }
}
