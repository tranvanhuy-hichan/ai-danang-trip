import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/lang.dart';
import '../../shared/widgets/language_sheet.dart';
import '../../shared/widgets/page_header.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authProvider);
    final lang = languageOf(Localizations.localeOf(context));
    final name = auth.isGuest ? l10n.guestMode : (auth.displayName ?? auth.email ?? '');
    final saved = ref.watch(savedProvider).length;
    final wallet = ref.watch(walletProvider).count;
    final trips = ref.watch(tripsProvider).length;

    Widget tile(IconData icon, String title, {String? subtitle, required VoidCallback onTap, Color? color, String? badge}) => Column(children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(children: [
                Icon(icon, size: 24, color: color ?? AppColors.accent),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5, color: color)),
                    if (subtitle != null) Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                  ]),
                ),
                if (badge != null) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(10)), child: Text(badge, style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700, fontSize: 12.5))),
                const SizedBox(width: 6),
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
          PageHeader(title: l10n.navMe, subtitle: context.t(const LText('Your account and activity', 'Tài khoản và hoạt động của bạn')), actions: [HeaderAction(icon: Icons.language_rounded, tooltip: l10n.language, onTap: () => showLanguageSheet(context))]),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Row(children: [
              CircleAvatar(radius: 30, backgroundColor: AppColors.accentSoft, backgroundImage: auth.user?.avatarUrl != null ? NetworkImage(auth.user!.avatarUrl!) : null, child: auth.user?.avatarUrl == null ? const Icon(Icons.person_rounded, size: 32, color: AppColors.accent) : null),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge),
                  if (auth.email != null) Text(auth.email!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            child: Row(children: [
              _Stat(value: '$trips', label: context.t(const LText('Trips', 'Chuyến đi'))),
              _Stat(value: '$saved', label: context.t(const LText('Saved', 'Đã lưu'))),
              _Stat(value: '$wallet', label: context.t(const LText('In wallet', 'Trong ví'))),
            ]),
          ),
          const Divider(),
          tile(Icons.favorite_border_rounded, context.t(const LText('Saved places', 'Địa điểm đã lưu')), badge: saved > 0 ? '$saved' : null, onTap: () => context.push('/saved')),
          tile(Icons.confirmation_number_outlined, context.t(const LText('Tickets & vouchers', 'Vé & voucher')), badge: wallet > 0 ? '$wallet' : null, onTap: () => context.push('/wallet')),
          tile(Icons.notifications_none_rounded, context.t(const LText('Notifications', 'Thông báo')), onTap: () => context.push('/notifications')),
          tile(Icons.language_rounded, l10n.language, subtitle: lang.nativeName, onTap: () => showLanguageSheet(context)),
          tile(Icons.manage_accounts_outlined, context.t(const LText('Account & privacy', 'Tài khoản & quyền riêng tư')), onTap: () => context.push('/me/settings')),
          tile(Icons.photo_library_outlined, l10n.photoCredits, onTap: () => _showCredits(context, l10n)),
          tile(Icons.logout_rounded, l10n.logout, color: AppColors.danger, onTap: () => ref.read(authProvider.notifier).signOut()),
        ]),
      ),
    );
  }

  void _showCredits(BuildContext context, AppLocalizations l10n) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.medium)),
        title: Text(l10n.photoCredits),
        content: const Text(
          'Photos: Wikimedia Commons contributors (Kuroczynski, Jpatokal, Steffen Schmitz, Vivu Vietnam, '
          'CEphoto/Uwe Aranas, DvTor8303, Ms Sarah Welch, Daderot) under CC BY-SA 4.0 / 3.0 and CC0; '
          'banner photo: danangfantasticity.com (eMagazine). Map data © OpenStreetMap contributors.\n\n'
          'Full list: app/assets/images/CREDITS.md. Preview images only.',
        ),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22, color: AppColors.accent)),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
        ]),
      );
}
