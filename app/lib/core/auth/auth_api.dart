import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart' show apiBaseUrl;

class AuthUser {
  const AuthUser({required this.id, required this.email, required this.displayName, required this.role, required this.language, required this.avatarUrl, required this.isGuest});

  final String id;
  final String? email;
  final String? displayName;
  final String role; // tourist | merchant | admin
  final String language;
  final String? avatarUrl;
  final bool isGuest;

  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
        id: j['id'] as String,
        email: j['email'] as String?,
        displayName: j['display_name'] as String?,
        role: j['role'] as String,
        language: j['language'] as String,
        avatarUrl: j['avatar_url'] as String?,
        isGuest: j['is_guest'] as bool,
      );
}

class AuthSession {
  const AuthSession({required this.accessToken, required this.refreshToken, required this.user});
  final String accessToken;
  final String refreshToken;
  final AuthUser user;

  factory AuthSession.fromJson(Map<String, dynamic> j) => AuthSession(
        accessToken: j['access_token'] as String,
        refreshToken: j['refresh_token'] as String,
        user: AuthUser.fromJson(j['user'] as Map<String, dynamic>),
      );
}

/// Lỗi xác thực với MÃ ỔN ĐỊNH (khớp `error.code` của backend) để giao diện dịch ra 10 ngôn ngữ.
/// Mã đặc biệt phía client: `network` (không kết nối được máy chủ), `unknown`.
class AuthException implements Exception {
  const AuthException(this.code, [this.message = '']);
  final String code;
  final String message;

  @override
  String toString() => 'AuthException($code)';
}

abstract class AuthApi {
  Future<AuthSession> register({required String name, required String email, required String password, required String role, required String language});
  Future<AuthSession> login({required String email, required String password});
  Future<AuthSession> refresh(String refreshToken);
  Future<AuthSession> guest({required String language});
  Future<AuthSession> google({required String idToken, required String role, required String language});
  Future<void> logout(String refreshToken);
  Future<String?> forgotPassword(String email);
  Future<void> resetPassword({required String token, required String newPassword});
}

class HttpAuthApi implements AuthApi {
  HttpAuthApi({String? baseUrl})
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl ?? apiBaseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
          contentType: Headers.jsonContentType,
        ));

  final Dio _dio;

  Future<AuthSession> _session(String path, Map<String, dynamic> body) async {
    try {
      final r = await _dio.post<Map<String, dynamic>>(path, data: body);
      return AuthSession.fromJson(r.data!);
    } on DioException catch (e) {
      throw _toAuthException(e);
    }
  }

  AuthException _toAuthException(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] is Map) {
      final err = data['error'] as Map;
      return AuthException(err['code'] as String? ?? 'unknown', err['message'] as String? ?? '');
    }
    final noResponse = e.type == DioExceptionType.connectionError || e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.receiveTimeout || e.response == null;
    return AuthException(noResponse ? 'network' : 'unknown');
  }

  @override
  Future<AuthSession> register({required String name, required String email, required String password, required String role, required String language}) =>
      _session('/auth/register', {'name': name, 'email': email, 'password': password, 'role': role, 'language': language});

  @override
  Future<AuthSession> login({required String email, required String password}) => _session('/auth/login', {'email': email, 'password': password});

  @override
  Future<AuthSession> refresh(String refreshToken) => _session('/auth/refresh', {'refresh_token': refreshToken});

  @override
  Future<AuthSession> guest({required String language}) => _session('/auth/guest', {'language': language});

  @override
  Future<AuthSession> google({required String idToken, required String role, required String language}) =>
      _session('/auth/oauth/google', {'id_token': idToken, 'role': role, 'language': language});

  @override
  Future<void> logout(String refreshToken) async {
    try {
      await _dio.post<void>('/auth/logout', data: {'refresh_token': refreshToken});
    } on DioException {
      // Đăng xuất phía máy chủ là "cố gắng hết sức"; phiên cục bộ vẫn bị xoá dù mất mạng.
    }
  }

  @override
  Future<String?> forgotPassword(String email) async {
    try {
      final r = await _dio.post<Map<String, dynamic>>('/auth/forgot-password', data: {'email': email});
      return r.data?['dev_token'] as String?;
    } on DioException catch (e) {
      throw _toAuthException(e);
    }
  }

  @override
  Future<void> resetPassword({required String token, required String newPassword}) async {
    try {
      await _dio.post<void>('/auth/reset-password', data: {'token': token, 'new_password': newPassword});
    } on DioException catch (e) {
      throw _toAuthException(e);
    }
  }
}

final authApiProvider = Provider<AuthApi>((ref) => HttpAuthApi());
