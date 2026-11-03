import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Nơi giữ refresh token giữa các lần mở app. Access token chỉ nằm trong bộ nhớ.
abstract class TokenStore {
  Future<String?> readRefreshToken();
  Future<void> saveRefreshToken(String token);
  Future<void> clear();
}

/// Lưu vào Keychain (iOS) / Keystore (Android) / bộ lưu trữ mã hoá của trình duyệt (web).
///
/// Trên web, mã hoá dùng Web Crypto — trình duyệt CHỈ cho phép trên HTTPS hoặc localhost. Khi chạy qua
/// `http://192.168.x.x` (thử trên điện thoại) thao tác sẽ ném lỗi; khi đó giữ token trong bộ nhớ
/// để đăng nhập vẫn hoạt động (chỉ mất phiên khi tải lại trang).
class SecureTokenStore implements TokenStore {
  static const _key = 'refresh_token';
  final _storage = const FlutterSecureStorage();
  String? _memory;

  @override
  Future<String?> readRefreshToken() async {
    try {
      return await _storage.read(key: _key) ?? _memory;
    } catch (_) {
      return _memory;
    }
  }

  @override
  Future<void> saveRefreshToken(String token) async {
    _memory = token;
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {
      // kho lưu trữ không khả dụng (vd. web trên HTTP): vẫn giữ trong bộ nhớ
    }
  }

  @override
  Future<void> clear() async {
    _memory = null;
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
  }
}

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());
