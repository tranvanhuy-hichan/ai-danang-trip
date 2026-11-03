import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'auth_api.dart' show AuthException;

/// Client ID lấy từ Google Cloud Console (KHÔNG phải bí mật). Truyền lúc chạy/build:
///   --dart-define=GOOGLE_WEB_CLIENT_ID=xxx.apps.googleusercontent.com
///   --dart-define=GOOGLE_IOS_CLIENT_ID=yyy.apps.googleusercontent.com   (chỉ iOS)
const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
const googleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

abstract class GoogleAuthService {
  /// Đã có Client ID chưa. Chưa có -> nút Google báo "chưa cấu hình" thay vì lỗi khó hiểu.
  bool get isConfigured;

  /// Android/iOS: mở màn chọn tài khoản Google, trả về ID token (null nếu người dùng huỷ).
  Future<String?> signIn();

  /// Web: Google bắt buộc dùng nút do Google vẽ; ID token được phát qua stream này sau khi người dùng đăng nhập.
  Stream<String> get webIdTokens;
}

class DefaultGoogleAuthService implements GoogleAuthService {
  bool _initialized = false;

  @override
  bool get isConfigured => googleWebClientId.isNotEmpty;

  Future<void> _init() async {
    if (_initialized) return;
    final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    await GoogleSignIn.instance.initialize(
      clientId: kIsWeb ? googleWebClientId : (isIos && googleIosClientId.isNotEmpty ? googleIosClientId : null),
      // Android/iOS cần serverClientId (= Web client ID) để nhận được ID token cho máy chủ xác minh
      serverClientId: kIsWeb ? null : googleWebClientId,
    );
    _initialized = true;
  }

  @override
  Future<String?> signIn() async {
    if (!isConfigured) throw const AuthException('google_not_configured');
    try {
      await _init();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const AuthException('google_failed');
      return idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw AuthException('google_failed', e.description ?? '');
    }
  }

  @override
  Stream<String> get webIdTokens async* {
    if (!isConfigured) return;
    await _init();
    await for (final event in GoogleSignIn.instance.authenticationEvents) {
      if (event is GoogleSignInAuthenticationEventSignIn) {
        final token = event.user.authentication.idToken;
        if (token != null) yield token;
      }
    }
  }
}

final googleAuthProvider = Provider<GoogleAuthService>((ref) => DefaultGoogleAuthService());
