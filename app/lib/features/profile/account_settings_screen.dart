import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/account_api.dart';
import '../../core/auth/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/lang.dart';

class AccountSettingsScreen extends ConsumerStatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  ConsumerState<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends ConsumerState<AccountSettingsScreen> {
  final _nameCtrl = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  Map<String, bool> _consents = {
    'location': true,
    'notification': true,
    'receipt_storage': false,
    'personalization': true,
  };
  String _currency = 'VND';
  String _pace = 'normal';

  @override
  void initState() {
    super.initState();
    _nameCtrl.text = ref.read(authProvider).displayName ?? '';
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final api = ref.read(accountApiProvider);
    try {
      final c = await api.getConsents();
      final p = await api.getPreferences();
      if (!mounted) return;
      setState(() {
        if (c.isNotEmpty) _consents = {..._consents, ...c};
        _currency = (p['preferred_currency'] as String?) ?? 'VND';
        _pace = (p['default_pace'] as String?) ?? 'normal';
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);
    try {
      final api = ref.read(accountApiProvider);
      final user = await api.updateMe(displayName: name);
      ref.read(authProvider.notifier).updateUser(user);
      await api.putPreferences({'preferred_currency': _currency, 'default_pace': _pace});
      await api.putConsents(_consents);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Saved', 'Đã lưu')))));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Could not save settings', 'Không thể lưu cài đặt')))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _upgradeGuest() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? err;
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setSt) => AlertDialog(
          title: Text(c.t(const LText('Upgrade guest account', 'Nâng cấp tài khoản khách'))),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: nameCtrl, decoration: InputDecoration(labelText: c.t(const LText('Name', 'Tên hiển thị')))),
            const SizedBox(height: 8),
            TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: c.t(const LText('Email', 'Email')))),
            const SizedBox(height: 8),
            TextField(controller: passCtrl, obscureText: true, decoration: InputDecoration(labelText: c.t(const LText('Password (min 8 chars)', 'Mật khẩu (≥ 8 ký tự)')))),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: AppColors.danger, fontSize: 12.5))),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
            FilledButton(
              onPressed: () async {
                try {
                  final session = await ref.read(accountApiProvider).upgradeGuest(
                        name: nameCtrl.text.trim(),
                        email: emailCtrl.text.trim(),
                        password: passCtrl.text,
                      );
                  await ref.read(authProvider.notifier).applySession(session);
                  if (c.mounted) Navigator.pop(c);
                  if (mounted) {
                    _nameCtrl.text = session.user.displayName ?? '';
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Account upgraded! Your trips are preserved.', 'Đã nâng cấp tài khoản! Các chuyến đi của bạn được giữ nguyên.')))));
                  }
                } catch (_) {
                  setSt(() => err = c.t(const LText('Check your email/password and try again.', 'Kiểm tra lại email/mật khẩu.')));
                }
              },
              child: Text(c.t(const LText('Upgrade', 'Nâng cấp'))),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportData() async {
    try {
      final data = await ref.read(accountApiProvider).exportMe();
      final pretty = const JsonEncoder.withIndent('  ').convert(data);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(c.t(const LText('Your exported data', 'Dữ liệu cá nhân'))),
          content: SizedBox(width: 400, child: SingleChildScrollView(child: SelectableText(pretty, style: const TextStyle(fontSize: 11.5)))),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: pretty));
                ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(c.t(const LText('Copied JSON', 'Đã sao chép JSON')))));
              },
              child: Text(c.t(const LText('Copy', 'Sao chép'))),
            ),
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK')),
          ],
        ),
      );
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Export failed', 'Không thể xuất dữ liệu')))));
    }
  }

  Future<void> _deleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.t(const LText('Delete account?', 'Xoá tài khoản?'))),
        content: Text(c.t(const LText('This action cannot be undone. All sessions will be revoked.', 'Hành động này không thể hoàn tác. Mọi phiên đăng nhập sẽ bị thu hồi.'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
          TextButton(onPressed: () => Navigator.pop(c, true), style: TextButton.styleFrom(foregroundColor: AppColors.danger), child: Text(c.t(const LText('Delete', 'Xoá')))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(accountApiProvider).deleteMe();
      await ref.read(authProvider.notifier).signOut();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Could not delete account', 'Không thể xoá tài khoản')))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.pop()), title: Text(context.t(const LText('Account & Privacy', 'Tài khoản & Quyền riêng tư')))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(20), children: [
              if (auth.isGuest)
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(AppRadius.medium)),
                  child: Row(children: [
                    const Icon(Icons.person_add_alt_1_rounded, color: AppColors.accent),
                    const SizedBox(width: 12),
                    Expanded(child: Text(context.t(const LText('Using guest mode. Upgrade to keep your trips across devices.', 'Đang dùng chế độ khách. Nâng cấp để đồng bộ chuyến đi giữa các thiết bị.')), style: const TextStyle(fontSize: 13))),
                    TextButton(onPressed: _upgradeGuest, child: Text(context.t(const LText('Upgrade', 'Nâng cấp')))),
                  ]),
                ),
              TextField(controller: _nameCtrl, decoration: InputDecoration(labelText: context.t(const LText('Display name', 'Tên hiển thị')))),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _pace,
                decoration: InputDecoration(labelText: context.t(const LText('Default travel pace', 'Nhịp độ mặc định'))),
                items: [
                  DropdownMenuItem(value: 'relaxed', child: Text(context.t(const LText('Relaxed', 'Thư giãn')))),
                  DropdownMenuItem(value: 'normal', child: Text(context.t(const LText('Balanced', 'Cân bằng')))),
                  DropdownMenuItem(value: 'busy', child: Text(context.t(const LText('Packed', 'Dày đặc')))),
                ],
                onChanged: (v) => setState(() => _pace = v ?? 'normal'),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _currency,
                decoration: InputDecoration(labelText: context.t(const LText('Preferred currency', 'Tiền tệ hiển thị'))),
                items: const ['VND', 'USD', 'KRW', 'JPY', 'EUR'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _currency = v ?? 'VND'),
              ),
              const SizedBox(height: 22),
              Text(context.t(const LText('Privacy consents', 'Quyền riêng tư')), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t(const LText('Location access', 'Vị trí gần đây'))),
                value: _consents['location'] ?? true,
                onChanged: (v) => setState(() => _consents['location'] = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t(const LText('Proactive trip alerts', 'Thông báo thời tiết & sự kiện'))),
                value: _consents['notification'] ?? true,
                onChanged: (v) => setState(() => _consents['notification'] = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t(const LText('AI personalization', 'Cá nhân hoá gợi ý AI'))),
                value: _consents['personalization'] ?? true,
                onChanged: (v) => setState(() => _consents['personalization'] = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t(const LText('Save scanned receipts', 'Lưu ảnh hoá đơn OCR'))),
                value: _consents['receipt_storage'] ?? false,
                onChanged: (v) => setState(() => _consents['receipt_storage'] = v),
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: _saving ? null : _saveProfile, child: Text(context.t(const LText('Save changes', 'Lưu thay đổi')))),
              const SizedBox(height: 20),
              OutlinedButton.icon(onPressed: _exportData, icon: const Icon(Icons.download_rounded), label: Text(context.t(const LText('Export my data (JSON)', 'Xuất dữ liệu cá nhân (JSON)')))),
              const SizedBox(height: 10),
              if (!auth.isGuest)
                TextButton.icon(
                  onPressed: _deleteAccount,
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  icon: const Icon(Icons.delete_forever_rounded),
                  label: Text(context.t(const LText('Delete account', 'Xoá tài khoản'))),
                ),
            ]),
    );
  }
}
