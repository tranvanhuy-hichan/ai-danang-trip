import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import 'auth_api.dart';

class AccountApi {
  AccountApi(this._dio);
  final Dio _dio;

  Future<AuthUser> updateMe({String? displayName, String? language}) async {
    final r = await _dio.patch<Map<String, dynamic>>('/me', data: {
      if (displayName != null) 'display_name': displayName,
      if (language != null) 'language': language,
    });
    return AuthUser.fromJson(r.data!);
  }

  Future<AuthSession> upgradeGuest({required String name, required String email, required String password}) async {
    final r = await _dio.post<Map<String, dynamic>>('/auth/guest:upgrade', data: {
      'name': name,
      'email': email,
      'password': password,
    });
    return AuthSession.fromJson(r.data!);
  }

  Future<void> deleteMe() => _dio.delete<void>('/me');

  Future<Map<String, dynamic>> exportMe() async {
    final r = await _dio.get<Map<String, dynamic>>('/me/export');
    return r.data ?? {};
  }

  Future<Map<String, bool>> getConsents() async {
    final r = await _dio.get<Map<String, dynamic>>('/me/consents');
    return (r.data ?? {}).map((k, v) => MapEntry(k, v == true));
  }

  Future<Map<String, bool>> putConsents(Map<String, bool> consents) async {
    final r = await _dio.put<Map<String, dynamic>>('/me/consents', data: {'consents': consents});
    return (r.data ?? {}).map((k, v) => MapEntry(k, v == true));
  }

  Future<Map<String, dynamic>> getPreferences() async {
    final r = await _dio.get<Map<String, dynamic>>('/me/preferences');
    return r.data ?? {};
  }

  Future<Map<String, dynamic>> putPreferences(Map<String, dynamic> prefs) async {
    final r = await _dio.put<Map<String, dynamic>>('/me/preferences', data: prefs);
    return r.data ?? {};
  }
}

final accountApiProvider = Provider((ref) => AccountApi(ref.watch(dioProvider)));
