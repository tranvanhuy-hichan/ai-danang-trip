import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/merchant_store.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/language_sheet.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/photo.dart';
import '../../shared/widgets/reveal.dart';

(Color, Color, LText) _statusStyle(PlaceStatus s) => switch (s) {
      PlaceStatus.approved => (AppColors.teal, AppColors.tealSoft, const LText('Live', 'Đang hiển thị')),
      PlaceStatus.pending => (AppColors.sun, AppColors.sunSoft, const LText('In review', 'Đang xét duyệt')),
      PlaceStatus.rejected => (AppColors.danger, const Color(0xFFFDECEA), const LText('Needs changes', 'Cần chỉnh sửa')),
      PlaceStatus.draft => (AppColors.muted, AppColors.surface, const LText('Draft', 'Bản nháp')),
    };

Future<void> _run(BuildContext context, Future<void> Function() action, LText done) async {
  final messenger = ScaffoldMessenger.of(context);
  final lang = context.lang;
  try {
    await action();
    messenger.showSnackBar(SnackBar(content: Text(done.of(lang))));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(const LText('Something went wrong. Try again.', 'Có lỗi xảy ra. Hãy thử lại.').of(lang))));
  }
}

Future<bool> _confirmDelete(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.t(const LText('Delete this place?', 'Xoá địa điểm này?'))),
        content: Text(name),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
          TextButton(onPressed: () => Navigator.pop(c, true), style: TextButton.styleFrom(foregroundColor: AppColors.danger), child: Text(c.t(const LText('Delete', 'Xoá')))),
        ],
      ),
    ) ??
    false;

Future<String?> _askReason(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(c.t(const LText('Reason for rejecting', 'Lý do từ chối'))),
      content: TextField(controller: controller, autofocus: true, maxLines: 3),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
        TextButton(onPressed: () => Navigator.pop(c, controller.text.trim().isEmpty ? null : controller.text.trim()), child: Text(c.t(const LText('Reject', 'Từ chối')))),
      ],
    ),
  );
}

/// Danh sách địa điểm của đối tác (F09/F10). Admin thấy tất cả và duyệt/từ chối.
class MerchantPlacesScreen extends ConsumerWidget {
  const MerchantPlacesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final places = ref.watch(merchantPlacesProvider);
    final isAdmin = ref.watch(authProvider).isAdmin;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PageHeader(
            title: context.t(isAdmin ? const LText('All places', 'Tất cả địa điểm') : const LText('My places', 'Địa điểm của tôi')),
            subtitle: '${places.length} ${context.t(const LText('places', 'địa điểm'))} · ${places.where((p) => p.status == PlaceStatus.approved).length} ${context.t(const LText('live', 'đang hiển thị'))}',
          ),
          Expanded(
            child: places.isEmpty
                ? Center(child: Text(context.t(const LText('No places yet', 'Chưa có địa điểm')), style: const TextStyle(color: AppColors.muted)))
                : ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: places.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 22),
                    itemBuilder: (_, i) {
                      final p = places[i];
                      final st = _statusStyle(p.status);
                      return Reveal(
                        index: i,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Photo(p.photo, aspectRatio: 16 / 9, child: Positioned(top: 10, left: 10, child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: st.$2, borderRadius: BorderRadius.circular(4)), child: Text(context.t(st.$3), style: TextStyle(color: st.$1, fontWeight: FontWeight.w800, fontSize: 11.5))))),
                          const SizedBox(height: 10),
                          Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                          Text('${p.address} · ${p.open}–${p.close}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                          const SizedBox(height: 8),
                          if (p.status == PlaceStatus.approved)
                            Row(children: [
                              _Metric(Icons.visibility_outlined, '${p.views}'),
                              _Metric(Icons.favorite_border_rounded, '${p.saves}'),
                              _Metric(Icons.luggage_outlined, '${p.adds}'),
                              const Spacer(),
                              Flexible(child: TextButton(onPressed: () => context.push('/poi/${p.slug}', extra: 'm-${p.id}'), child: Text(context.t(const LText('Preview as traveller', 'Xem như du khách')), maxLines: 1, overflow: TextOverflow.ellipsis))),
                            ])
                          else if (p.status == PlaceStatus.pending)
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: AppColors.sunSoft, borderRadius: BorderRadius.circular(AppRadius.medium)),
                              child: Text(
                                isAdmin
                                    ? context.t(const LText('Waiting for your review.', 'Đang chờ bạn duyệt.'))
                                    : context.t(const LText('An admin is reviewing your place. Usually within 48 hours.', 'Quản trị viên đang xét duyệt. Thường trong 48 giờ.')),
                                style: const TextStyle(fontSize: 13),
                              ),
                            )
                          else if (p.status == PlaceStatus.rejected && p.rejectReason != null)
                            Text('${context.t(const LText('Reason', 'Lý do'))}: ${p.rejectReason}', style: const TextStyle(color: AppColors.danger, fontSize: 13)),
                          const SizedBox(height: 6),
                          Wrap(spacing: 8, children: [
                            if (isAdmin && p.status != PlaceStatus.approved)
                              FilledButton.icon(
                                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                                onPressed: () => _run(context, () => ref.read(merchantPlacesProvider.notifier).review(p.id!, approve: true), const LText('Approved — it now appears to travellers', 'Đã duyệt — địa điểm đã hiển thị với du khách')),
                                icon: const Icon(Icons.check_rounded, size: 18),
                                label: Text(context.t(const LText('Approve', 'Duyệt'))),
                              ),
                            if (isAdmin && p.status != PlaceStatus.rejected)
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), foregroundColor: AppColors.danger),
                                onPressed: () async {
                                  final reason = await _askReason(context);
                                  if (reason != null && context.mounted) await _run(context, () => ref.read(merchantPlacesProvider.notifier).review(p.id!, approve: false, reason: reason), const LText('Rejected', 'Đã từ chối'));
                                },
                                icon: const Icon(Icons.close_rounded, size: 18),
                                label: Text(context.t(const LText('Reject', 'Từ chối'))),
                              ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                              onPressed: () => context.push('/m/places/edit', extra: p),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: Text(context.t(const LText('Edit', 'Sửa'))),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                              onPressed: () => _showPricesSheet(context, ref, p),
                              icon: const Icon(Icons.receipt_long_outlined, size: 18),
                              label: Text(context.t(const LText('Menu / Prices', 'Bảng giá'))),
                            ),
                            if (p.status == PlaceStatus.draft)
                              FilledButton.icon(
                                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                                onPressed: () => _run(context, () => ref.read(merchantPlacesProvider.notifier).submitDraft(p.id!), const LText('Submitted for review', 'Đã gửi duyệt')),
                                icon: const Icon(Icons.send_rounded, size: 16),
                                label: Text(context.t(const LText('Submit', 'Gửi duyệt'))),
                              ),
                            if (p.status == PlaceStatus.approved)
                              PopupMenuButton<String>(
                                onSelected: (v) => _run(context, () => ref.read(merchantPlacesProvider.notifier).setStatusNow(p.id!, v), const LText('Status updated', 'Đã cập nhật trạng thái')),
                                itemBuilder: (_) => [
                                  PopupMenuItem(value: 'open', child: Text(context.t(const LText('Open normally', 'Mở bình thường')))),
                                  PopupMenuItem(value: 'closed_today', child: Text(context.t(const LText('Closed today', 'Tạm đóng hôm nay')))),
                                  PopupMenuItem(value: 'sold_out', child: Text(context.t(const LText('Sold out / Full', 'Hết chỗ / Hết món')))),
                                ],
                                child: Chip(label: Text(p.statusNow == 'open' ? context.t(const LText('Status: Open', 'Đang mở')) : (p.statusNow == 'closed_today' ? context.t(const LText('Closed today', 'Tạm đóng')) : context.t(const LText('Sold out', 'Hết chỗ'))))),
                              ),
                            TextButton.icon(
                              style: TextButton.styleFrom(minimumSize: const Size(0, 40), foregroundColor: AppColors.danger),
                              onPressed: () async {
                                if (await _confirmDelete(context, p.name) && context.mounted) await _run(context, () => ref.read(merchantPlacesProvider.notifier).remove(p.id!), const LText('Place deleted', 'Đã xoá địa điểm'));
                              },
                              icon: const Icon(Icons.delete_outline_rounded, size: 18),
                              label: Text(context.t(const LText('Delete', 'Xoá'))),
                            ),
                          ]),
                        ]),
                      );
                    },
                  ),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: PrimaryButton(icon: Icons.add_rounded, label: context.t(const LText('Add a place', 'Thêm địa điểm')), onPressed: () => context.push('/m/places/new'))),
        ]),
      ),
    );
  }
}

Future<void> _showPricesSheet(BuildContext context, WidgetRef ref, MerchantPlace place) async {
  if (place.id == null) return;
  final api = ref.read(merchantApiProvider);
  var items = await api.prices(place.id!);
  if (!context.mounted) return;
  final nameCtrl = TextEditingController();
  final amtCtrl = TextEditingController();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => StatefulBuilder(
      builder: (c, setSt) => Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + MediaQuery.viewInsetsOf(c).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${c.t(const LText('Menu / Prices', 'Bảng giá / Thực đơn'))} · ${place.name}', style: Theme.of(c).textTheme.titleMedium),
          const SizedBox(height: 12),
          for (final it in items)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text('${it['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${it['kind']} · ${it['amount']}đ'),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 18),
                onPressed: () async {
                  await api.deletePrice(place.id!, it['id'] as String);
                  items = await api.prices(place.id!);
                  setSt(() {});
                },
              ),
            ),
          const Divider(),
          Row(children: [
            Expanded(flex: 2, child: TextField(controller: nameCtrl, decoration: InputDecoration(labelText: c.t(const LText('Item name', 'Tên món / vé'))))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: c.t(const LText('Price', 'Giá (đ)'))))),
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(52, 48)),
              onPressed: () async {
                final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
                if (nameCtrl.text.trim().isEmpty) return;
                await api.addPrice(place.id!, {'kind': 'dish', 'name': nameCtrl.text.trim(), 'amount': amt});
                nameCtrl.clear();
                amtCtrl.clear();
                items = await api.prices(place.id!);
                setSt(() {});
              },
              child: const Icon(Icons.add_rounded),
            ),
          ]),
        ]),
      ),
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.icon, this.value);
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(right: 16), child: Row(children: [Icon(icon, size: 16, color: AppColors.muted), const SizedBox(width: 4), Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))]));
}

/// Tài khoản đối tác.
class MerchantAccountScreen extends ConsumerWidget {
  const MerchantAccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authProvider);
    final lang = languageOf(Localizations.localeOf(context));

    Widget tile(IconData icon, String title, {String? subtitle, required VoidCallback onTap, Color? color}) => Column(children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(children: [
                Icon(icon, color: color ?? AppColors.accent),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5, color: color)), if (subtitle != null) Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 13))])),
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
              ]),
            ),
          ),
          const Divider(indent: 60),
        ]);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(children: [
          PageHeader(title: context.t(const LText('Account', 'Tài khoản')), subtitle: context.t(const LText('Business partner', 'Đối tác kinh doanh'))),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Row(children: [
              const CircleAvatar(radius: 30, backgroundColor: AppColors.accentSoft, child: Icon(Icons.storefront_rounded, size: 30, color: AppColors.accent)),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(auth.displayName ?? '', style: Theme.of(context).textTheme.titleLarge), Text(auth.email ?? '', style: const TextStyle(color: AppColors.muted, fontSize: 13)), const SizedBox(height: 4), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(4)), child: Text(auth.isAdmin ? 'Admin' : l10n.roleMerchant, style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700, fontSize: 12)))])),
            ]),
          ),
          const Divider(),
          tile(Icons.language_rounded, l10n.language, subtitle: lang.nativeName, onTap: () => showLanguageSheet(context)),
          tile(Icons.logout_rounded, l10n.logout, color: AppColors.danger, onTap: () => ref.read(authProvider.notifier).signOut()),
        ]),
      ),
    );
  }
}
