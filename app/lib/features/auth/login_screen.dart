import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_api.dart' show AuthException;
import '../../core/auth/auth_controller.dart';
import '../../core/auth/google_auth.dart';
import '../../core/auth/google_web_button.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/language_sheet.dart';
import '../../shared/widgets/photo.dart';

enum _Mode { login, signUp }

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String _errorText(AppLocalizations l10n, String code) => switch (code) {
      'invalid_credentials' => l10n.errInvalidCredentials,
      'email_taken' => l10n.errEmailTaken,
      'too_many_attempts' => l10n.errTooManyAttempts,
      'network' => l10n.errNetwork,
      'account_locked' => l10n.errAccountLocked,
      'google_not_configured' => l10n.errGoogleNotConfigured,
      'google_failed' || 'invalid_google_token' || 'google_email_unverified' => l10n.errGoogleFailed,
      _ => l10n.errorGeneric,
    };

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  _Mode _mode = _Mode.login;
  UserRole _role = UserRole.tourist;
  bool _showPassword = false;
  bool _busy = false;
  String? _error; // mã lỗi từ máy chủ/Google
  String? _nameErr, _emailErr, _passwordErr; // lỗi kiểm tra tại chỗ (đã dịch)
  StreamSubscription<String>? _googleSub;

  @override
  void initState() {
    super.initState();
    // Web: token Google đến từ nút do Google vẽ
    if (kIsWeb) {
      _googleSub = ref.read(googleAuthProvider).webIdTokens.listen(_signInWithGoogleToken, onError: (_) => _fail('google_failed'));
    }
  }

  @override
  void dispose() {
    _googleSub?.cancel();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _fail(String code) {
    if (mounted) setState(() => _error = code);
  }

  bool _validate(AppLocalizations l10n) {
    final signUp = _mode == _Mode.signUp;
    final email = _email.text.trim();
    setState(() {
      _nameErr = signUp && _name.text.trim().isEmpty ? l10n.errNameRequired : null;
      _emailErr = _emailRe.hasMatch(email) ? null : l10n.errEmailInvalid;
      // Đăng nhập: chỉ cần không rỗng (mật khẩu cũ có thể ngắn hơn quy tắc hiện tại); đăng ký: tối thiểu 8 ký tự
      _passwordErr = signUp ? (_password.text.length >= 8 ? null : l10n.errPasswordShort) : (_password.text.isEmpty ? l10n.errPasswordShort : null);
    });
    return _nameErr == null && _emailErr == null && _passwordErr == null;
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on AuthException catch (e) {
      _fail(e.code);
    } catch (_) {
      _fail('unknown');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (!_validate(AppLocalizations.of(context))) return;
    final auth = ref.read(authProvider.notifier);
    final email = _email.text.trim();
    await _run(() => _mode == _Mode.login
        ? auth.signIn(email, _password.text)
        : auth.signUp(name: _name.text.trim(), email: email, password: _password.text, role: _role.name));
  }

  Future<void> _signInWithGoogleToken(String idToken) =>
      _run(() => ref.read(authProvider.notifier).signInWithGoogle(idToken, role: _mode == _Mode.signUp ? _role.name : 'tourist'));

  /// Android/iOS (và web khi chưa cấu hình để hiện thông báo rõ ràng).
  Future<void> _googleNative() => _run(() async {
        final token = await ref.read(googleAuthProvider).signIn();
        if (token == null) return; // người dùng huỷ
        await ref.read(authProvider.notifier).signInWithGoogle(token, role: _mode == _Mode.signUp ? _role.name : 'tourist');
      });

  Future<void> _showForgotPassword() async {
    final emailCtrl = TextEditingController(text: _email.text.trim());
    final tokenCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    var step = 0;
    String? msg;
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setSt) => AlertDialog(
          title: Text(c.t(const LText('Reset password', 'Đặt lại mật khẩu'))),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            if (step == 0)
              TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: c.t(const LText('Email', 'Email'))))
            else ...[
              TextField(controller: tokenCtrl, decoration: InputDecoration(labelText: c.t(const LText('Reset token', 'Mã đặt lại')))),
              const SizedBox(height: 8),
              TextField(controller: passCtrl, obscureText: true, decoration: InputDecoration(labelText: c.t(const LText('New password (min 8 chars)', 'Mật khẩu mới (≥ 8 ký tự)')))),
            ],
            if (msg != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(msg!, style: const TextStyle(color: AppColors.accent, fontSize: 12.5))),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(c.t(const LText('Cancel', 'Huỷ')))),
            FilledButton(
              onPressed: () async {
                final api = ref.read(authApiProvider);
                try {
                  if (step == 0) {
                    final devToken = await api.forgotPassword(emailCtrl.text.trim());
                    if (devToken != null) tokenCtrl.text = devToken;
                    setSt(() {
                      step = 1;
                      msg = devToken != null
                          ? c.t(const LText('Dev reset token prefilled.', 'Đã điền sẵn mã đặt lại (dev).'))
                          : c.t(const LText('Check your email for the reset token.', 'Kiểm tra email để lấy mã đặt lại.'));
                    });
                  } else {
                    await api.resetPassword(token: tokenCtrl.text.trim(), newPassword: passCtrl.text);
                    if (c.mounted) Navigator.pop(c);
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(const LText('Password updated. Please log in.', 'Đã đổi mật khẩu. Hãy đăng nhập lại.')))));
                  }
                } catch (_) {
                  setSt(() => msg = c.t(const LText('Could not complete request.', 'Không thể thực hiện yêu cầu.')));
                }
              },
              child: Text(c.t(step == 0 ? const LText('Send', 'Gửi mã') : const LText('Confirm', 'Xác nhận'))),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lang = languageOf(Localizations.localeOf(context));
    final signUp = _mode == _Mode.signUp;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(children: [
          SizedBox(
            height: 250,
            child: Stack(fit: StackFit.expand, children: [
              const Photo('assets/images/hero.jpg', radius: 0, alignment: Alignment(-0.35, 0)),
              const DecoratedBox(decoration: photoScrimTop),
              const DecoratedBox(decoration: photoScrimBottom),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 16, 20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    // Nút đổi ngôn ngữ: hiện tên ngôn ngữ đang dùng
                    Align(
                      alignment: Alignment.centerRight,
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(AppRadius.medium),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.medium),
                          onTap: () => showLanguageSheet(context),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.language_rounded, color: Colors.white, size: 18),
                              const SizedBox(width: 6),
                              Text(lang.nativeName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 18),
                            ]),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(l10n.appName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 28)),
                    const SizedBox(height: 2),
                    Text(l10n.slogan, style: const TextStyle(color: Colors.white, fontSize: 14.5)),
                  ]),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  // Tab Đăng nhập / Đăng ký (chữ gạch chân)
                  Row(children: [
                    _ModeTab(label: l10n.logIn, selected: !signUp, onTap: () => setState(() => _mode = _Mode.login)),
                    _ModeTab(label: l10n.signUp, selected: signUp, onTap: () => setState(() => _mode = _Mode.signUp)),
                  ]),
                  const Divider(height: 1),
                  const SizedBox(height: 22),

                  if (signUp) ...[
                    Text(l10n.iAmA, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: _RoleBox(icon: Icons.luggage_outlined, title: l10n.roleTourist, hint: l10n.roleTouristHint, selected: _role == UserRole.tourist, onTap: () => setState(() => _role = UserRole.tourist))),
                      const SizedBox(width: 10),
                      Expanded(child: _RoleBox(icon: Icons.storefront_outlined, title: l10n.roleMerchant, hint: l10n.roleMerchantHint, selected: _role == UserRole.merchant, onTap: () => setState(() => _role = UserRole.merchant))),
                    ]),
                    const SizedBox(height: 16),
                    TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: InputDecoration(labelText: l10n.fullName, errorText: _nameErr)),
                    const SizedBox(height: 12),
                  ],
                  TextField(controller: _email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email], decoration: InputDecoration(labelText: l10n.email, errorText: _emailErr)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: !_showPassword,
                    decoration: InputDecoration(
                      labelText: l10n.password,
                      errorText: _passwordErr,
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _showPassword = !_showPassword),
                        icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppColors.muted),
                      ),
                    ),
                    onSubmitted: (_) => _busy ? null : _submit(),
                  ),
                  if (!signUp)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _busy ? null : _showForgotPassword,
                        child: Text(context.t(const LText('Forgot password?', 'Quên mật khẩu?'))),
                      ),
                    ),
                  const SizedBox(height: 14),
                  if (_error != null) ...[
                    _ErrorBanner(text: _errorText(l10n, _error!)),
                    const SizedBox(height: 14),
                  ],
                  PrimaryButton(label: signUp ? l10n.createAccount : l10n.logIn, loading: _busy, onPressed: _submit),
                  const SizedBox(height: 18),
                  Row(children: [
                    const Expanded(child: Divider()),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Text(l10n.orDivider, style: const TextStyle(color: AppColors.muted))),
                    const Expanded(child: Divider()),
                  ]),
                  const SizedBox(height: 18),
                  _GoogleButton(
                    label: l10n.continueWithGoogle,
                    busy: _busy,
                    onNativePressed: _googleNative,
                  ),
                  const SizedBox(height: 6),
                  Text(l10n.termsNote, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 11.5, height: 1.4)),
                  const SizedBox(height: 10),
                  // Phải là TextButton cuối cùng trên màn hình (test dựa vào đây)
                  TextButton(onPressed: _busy ? null : () => _run(ref.read(authProvider.notifier).continueAsGuest), child: Text(l10n.tryWithoutAccount)),
                  Text(l10n.mockDataNote, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: selected ? AppColors.accent : Colors.transparent, width: 2.5))),
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? AppColors.accent : AppColors.muted)),
          ),
        ),
      );
}

class _RoleBox extends StatelessWidget {
  const _RoleBox({required this.icon, required this.title, required this.hint, required this.selected, required this.onTap});
  final IconData icon;
  final String title;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? AppColors.accentSoft : Colors.white,
            border: Border.all(color: selected ? AppColors.accent : AppColors.line, width: selected ? 1.6 : 1),
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 22, color: selected ? AppColors.accent : AppColors.ink),
            const SizedBox(height: 8),
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 2),
            Text(hint, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12, height: 1.3)),
          ]),
        ),
      );
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.07),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.4)),
          borderRadius: BorderRadius.circular(AppRadius.medium),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.danger),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.danger, fontSize: 13.5, height: 1.35))),
        ]),
      );
}

/// Web đã cấu hình Client ID: dùng nút do Google vẽ. Còn lại: nút tuỳ chỉnh (native, hoặc báo "chưa cấu hình").
class _GoogleButton extends ConsumerWidget {
  const _GoogleButton({required this.label, required this.busy, required this.onNativePressed});
  final String label;
  final bool busy;
  final VoidCallback onNativePressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configured = ref.watch(googleAuthProvider).isConfigured;
    if (kIsWeb && configured) {
      return IgnorePointer(ignoring: busy, child: Center(child: SizedBox(height: 44, child: buildGoogleWebButton())));
    }
    return OutlinedButton.icon(
      onPressed: busy ? null : onNativePressed,
      icon: const Text('G', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.accent)),
      label: Text(label),
    );
  }
}
