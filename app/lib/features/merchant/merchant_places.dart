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

/// Danh sách địa điểm của đối tác (F09/F10).
class MerchantPlacesScreen extends ConsumerWidget {
  const MerchantPlacesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final places = ref.watch(merchantPlacesProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PageHeader(
            title: context.t(const LText('My places', 'Địa điểm của tôi')),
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
                              Flexible(child: TextButton(onPressed: () => context.push('/poi/m-${p.id}', extra: 'm-${p.id}'), child: Text(context.t(const LText('Preview as traveller', 'Xem như du khách')), maxLines: 1, overflow: TextOverflow.ellipsis))),
                            ])
                          else if (p.status == PlaceStatus.pending)
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: AppColors.sunSoft, borderRadius: BorderRadius.circular(AppRadius.medium)),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(context.t(const LText('An admin is reviewing your place. Usually within 48 hours.', 'Quản trị viên đang xét duyệt. Thường trong 48 giờ.')), style: const TextStyle(fontSize: 13)),
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                                  onPressed: () {
                                    ref.read(merchantPlacesProvider.notifier).approve(p.id);
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Approved — it now appears to travellers', 'Đã duyệt — địa điểm đã hiển thị với du khách')))));
                                  },
                                  icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
                                  label: Text(context.t(const LText('Demo: simulate admin approval', 'Demo: giả lập admin duyệt'))),
                                ),
                              ]),
                            ),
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
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(auth.displayName ?? '', style: Theme.of(context).textTheme.titleLarge), Text(auth.email ?? '', style: const TextStyle(color: AppColors.muted, fontSize: 13)), const SizedBox(height: 4), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(4)), child: Text(l10n.roleMerchant, style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700, fontSize: 12)))])),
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
