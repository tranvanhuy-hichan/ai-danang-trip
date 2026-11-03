// Kiểm thử HttpAuthApi với backend THẬT. Chỉ chạy khi có biến môi trường LIVE_API:
//   (cd backend && .venv/bin/uvicorn app.main:app --port 8000) &
//   LIVE_API=http://localhost:8000/api/v1 flutter test test/live
import 'dart:io';

import 'package:danangtrip_app/core/auth/auth_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final base = Platform.environment['LIVE_API'];

  group('HttpAuthApi (backend thật)', () {
    late HttpAuthApi api;
    final email = 'live-${DateTime.now().microsecondsSinceEpoch}@test.danangtrip';
    const password = 'live-pass-12345';

    setUp(() => api = HttpAuthApi(baseUrl: base));

    test('đăng ký -> đăng nhập -> refresh xoay vòng -> đăng xuất', () async {
      final reg = await api.register(name: 'Live Test', email: email, password: password, role: 'tourist', language: 'vi');
      expect(reg.user.email, email);
      expect(reg.user.role, 'tourist');
      expect(reg.accessToken, isNotEmpty);

      final login = await api.login(email: email, password: password);
      expect(login.user.id, reg.user.id);

      final next = await api.refresh(login.refreshToken);
      expect(next.refreshToken, isNot(login.refreshToken)); // đã xoay vòng
      await expectLater(api.refresh(login.refreshToken), throwsA(isA<AuthException>().having((e) => e.code, 'code', 'invalid_refresh_token')));

      await api.logout(next.refreshToken);
      await expectLater(api.refresh(next.refreshToken), throwsA(isA<AuthException>()));
    });

    test('mã lỗi từ máy chủ được giữ nguyên', () async {
      await expectLater(api.login(email: email, password: 'sai-mat-khau-1'), throwsA(isA<AuthException>().having((e) => e.code, 'code', 'invalid_credentials')));
      await expectLater(api.register(name: 'Dup', email: email, password: password, role: 'tourist', language: 'en'), throwsA(isA<AuthException>().having((e) => e.code, 'code', 'email_taken')));
      await expectLater(api.google(idToken: 'x' * 30, role: 'tourist', language: 'en'), throwsA(isA<AuthException>().having((e) => e.code, 'code', 'google_not_configured')));
    });

    test('khách', () async {
      final g = await api.guest(language: 'ko');
      expect(g.user.isGuest, isTrue);
      expect(g.user.email, isNull);
    });

    test('không kết nối được máy chủ -> mã network', () async {
      final down = HttpAuthApi(baseUrl: 'http://127.0.0.1:1/api/v1');
      await expectLater(down.login(email: 'a@b.co', password: 'whatever1'), throwsA(isA<AuthException>().having((e) => e.code, 'code', 'network')));
    });
  }, skip: base == null ? 'đặt LIVE_API để chạy' : false);
}
