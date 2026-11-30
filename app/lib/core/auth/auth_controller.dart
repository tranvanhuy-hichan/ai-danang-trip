import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/locale_controller.dart';
import 'auth_api.dart';
import 'token_store.dart';

/// Vai trò chọn khi đăng ký (admin KHÔNG tạo được qua đăng ký công khai).
enum UserRole { tourist, merchant }

/// `unknown` = đang khôi phục phiên đã lưu khi mở app (hiện màn splash).
enum AuthStatus { unknown, signedOut, guest, signedIn }

class AuthState {
  const AuthState(this.status, {this.user});
  final AuthStatus status;
  final AuthUser? user;

  bool get isSignedOut => status == AuthStatus.signedOut;
  bool get isUnknown => status == AuthStatus.unknown;
  bool get isGuest => status == AuthStatus.guest;
  String? get email => user?.email;
  String? get displayName => user?.displayName;
  bool get isAdmin => user?.role == 'admin';
  /// Cổng đối tác (/m/*) chỉ dành cho merchant; admin dùng cổng riêng (/admin/*).
  bool get isMerchant => user?.role == 'merchant';
}

class AuthController extends Notifier<AuthState> {
  // Cờ dev: --dart-define=AUTO_GUEST=true bỏ qua đăng nhập (chụp ảnh/phát triển) — không gọi máy chủ.
  static const _autoGuest = bool.fromEnvironment('AUTO_GUEST');

  String? _accessToken;
  Future<AuthSession>? _refreshing; // gộp nhiều lần refresh đồng thời thành 1

  /// Access token hiện tại (dùng bởi Dio interceptor).
  String? get accessToken => _accessToken;

  AuthApi get _api => ref.read(authApiProvider);
  TokenStore get _store => ref.read(tokenStoreProvider);
  String get _language => languageOf(ref.read(localeProvider)).apiCode;

  @override
  AuthState build() {
    if (_autoGuest) return const AuthState(AuthStatus.guest);
    Future.microtask(_restore);
    return const AuthState(AuthStatus.unknown);
  }

  /// Kho lưu token hỏng không được làm app kẹt ở splash hay chặn đăng xuất.
  Future<String?> _readToken() async {
    try {
      return await _store.readRefreshToken();
    } catch (_) {
      return null;
    }
  }

  Future<void> _clearToken() async {
    try {
      await _store.clear();
    } catch (_) {}
  }

  Future<void> _restore() async {
    final token = await _readToken();
    if (token == null) {
      state = const AuthState(AuthStatus.signedOut);
      return;
    }
    try {
      await _apply(await _api.refresh(token));
    } on AuthException catch (e) {
      // Token hết hạn/bị thu hồi -> xoá. Lỗi mạng -> giữ token để lần sau thử lại.
      if (e.code != 'network') await _clearToken();
      state = const AuthState(AuthStatus.signedOut);
    }
  }

  Future<void> _apply(AuthSession s) async {
    _accessToken = s.accessToken;
    try {
      await _store.saveRefreshToken(s.refreshToken);
    } catch (_) {
      // Không lưu được phiên (kho lưu trữ hỏng) vẫn cho đăng nhập; chỉ mất khả năng nhớ phiên.
    }
    state = AuthState(s.user.isGuest ? AuthStatus.guest : AuthStatus.signedIn, user: s.user);
  }

  /// Các hàm dưới ném [AuthException] để màn hình hiển thị lỗi.
  Future<void> signIn(String email, String password) async => _apply(await _api.login(email: email, password: password));

  Future<void> signUp({required String name, required String email, required String password, required String role}) async =>
      _apply(await _api.register(name: name, email: email, password: password, role: role, language: _language));

  Future<void> signInWithGoogle(String idToken, {String role = 'tourist'}) async =>
      _apply(await _api.google(idToken: idToken, role: role, language: _language));

  Future<void> applySession(AuthSession s) => _apply(s);

  void updateUser(AuthUser user) {
    state = AuthState(user.isGuest ? AuthStatus.guest : AuthStatus.signedIn, user: user);
  }

  /// Chế độ khách. Mất mạng vẫn vào được (khách cục bộ, chưa có phiên máy chủ) để app dùng thử offline.
  Future<void> continueAsGuest() async {
    try {
      await _apply(await _api.guest(language: _language));
    } on AuthException catch (e) {
      if (e.code != 'network') rethrow;
      _accessToken = null;
      state = const AuthState(AuthStatus.guest);
    }
  }

  /// Gọi khi access token hết hạn. Trả về token mới hoặc null nếu phiên không còn.
  Future<String?> refreshAccessToken() async {
    final token = await _readToken();
    if (token == null) return null;
    try {
      final session = await (_refreshing ??= _api.refresh(token));
      await _apply(session);
      return session.accessToken;
    } on AuthException catch (e) {
      if (e.code != 'network') await signOut();
      return null;
    } finally {
      _refreshing = null;
    }
  }

  Future<void> signOut() async {
    final token = await _readToken();
    _accessToken = null;
    await _clearToken();
    state = const AuthState(AuthStatus.signedOut);
    if (token != null) await _api.logout(token);
  }
}

final authProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);
