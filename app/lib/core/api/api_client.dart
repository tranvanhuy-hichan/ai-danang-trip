import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';
import '../l10n/locale_controller.dart';

/// Địa chỉ backend. Đổi bằng: flutter run --dart-define=API_BASE_URL=http://host:8000/api/v1
/// (Android emulator truy cập máy host qua 10.0.2.2).
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:8000/api/v1',
);

/// Dio dùng chung cho các API CẦN đăng nhập: tự gắn `Authorization` + `Accept-Language`,
/// và khi gặp 401 `token_expired` thì refresh một lần rồi gửi lại.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: apiBaseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 30),
    headers: {'Accept': 'application/json'},
  ));

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) {
      options.headers['Accept-Language'] = languageOf(ref.read(localeProvider)).apiCode;
      final token = ref.read(authProvider.notifier).accessToken;
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    },
    onError: (e, handler) async {
      final data = e.response?.data;
      final expired = e.response?.statusCode == 401 && data is Map && (data['error'] as Map?)?['code'] == 'token_expired';
      if (!expired || e.requestOptions.extra['retried'] == true) return handler.next(e);

      final fresh = await ref.read(authProvider.notifier).refreshAccessToken();
      if (fresh == null) return handler.next(e);
      final retry = e.requestOptions
        ..headers['Authorization'] = 'Bearer $fresh'
        ..extra['retried'] = true;
      try {
        handler.resolve(await dio.fetch<dynamic>(retry));
      } on DioException catch (err) {
        handler.next(err);
      }
    },
  ));
  return dio;
});
