import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:danangtrip_app/data/repositories.dart';
import 'package:danangtrip_app/shared/models/trip_request.dart';
import 'package:danangtrip_app/shared/widgets/app_button.dart';

import 'helpers.dart';

Future<void> _tapGuest(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('chưa đăng nhập -> màn đăng nhập, "dùng thử" vào được Home', (tester) async {
    await tester.pumpWidget(await pumpApp(locale: 'en'));
    await tester.pumpAndSettle();

    expect(find.text('Log in'), findsWidgets); // tab + nút
    await _tapGuest(tester, find.text('Try without account'));

    await tester.scrollUntilVisible(find.text('New trip'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('New trip'), findsWidgets); // nút trên Home
    expect(find.text('Home'), findsOneWidget); // tab đang chọn hiện nhãn
  });

  testWidgets('đổi ngôn ngữ sang tiếng Việt', (tester) async {
    await tester.pumpWidget(await pumpApp(locale: 'vi'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng nhập'), findsWidgets);
  });

  testWidgets('wizard tạo lịch trình rồi hiện các ngày', (tester) async {
    await tester.pumpWidget(await pumpApp(locale: 'en'));
    await tester.pumpAndSettle();
    await _tapGuest(tester, find.text('Try without account'));

    await tester.scrollUntilVisible(find.text('New trip'), 200, scrollable: find.byType(Scrollable).first);
    // đẩy thêm để nút không nằm sau thanh điều hướng nổi
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New trip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create plan'));
    await tester.pump(const Duration(seconds: 3)); // agent giả lập chạy 2s
    await tester.pumpAndSettle();

    expect(find.text('Day 1'), findsOneWidget);
    expect(find.text('Day 3'), findsOneWidget);
  });

  for (final code in ['de', 'ru', 'th', 'ja']) {
    testWidgets('không tràn layout trên điện thoại hẹp (360x740) — $code', (tester) async {
      tester.view.physicalSize = const Size(360 * 2, 740 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(await pumpApp(locale: code));
      await tester.pumpAndSettle();
      // login -> guest -> các tab -> wizard (3 bước); lỗi tràn sẽ làm test fail
      await _tapGuest(tester, find.byType(TextButton).last);
      for (final icon in [Icons.explore_outlined, Icons.luggage_outlined, Icons.person_outline_rounded]) {
        await tester.tap(find.byIcon(icon));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byIcon(Icons.luggage_outlined)); // Trip tab -> nút tạo chuyến
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byType(PrimaryButton).last);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }

  const signUpLabel = {'en': 'Sign up', 'de': 'Registrieren', 'ru': 'Регистрация'};
  for (final code in signUpLabel.keys) {
    testWidgets('đăng ký (chọn vai trò) không tràn layout trên điện thoại hẹp — $code', (tester) async {
      tester.view.physicalSize = const Size(360 * 2, 740 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(await pumpApp(locale: code));
      await tester.pumpAndSettle();
      await tester.tap(find.text(signUpLabel[code]!)); // tab Đăng ký
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.storefront_outlined), findsOneWidget); // ô chọn vai trò đối tác
      await tester.tap(find.byIcon(Icons.storefront_outlined));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('4 tab đúng đích: Me -> Tài khoản, Chat mở từ Home', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await pumpApp(locale: 'en', store: MemoryTokenStore('valid-refresh')));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.person_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Photo credits'), findsOneWidget); // màn Tài khoản
    expect(find.text('Log out'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Local guide'), 200, scrollable: find.byType(Scrollable).first);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Local guide'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget); // ô nhập của màn chat
  });

  group('luồng đăng nhập / đăng ký', () {
    Future<void> fill(WidgetTester t, String label, String text) async {
      await t.enterText(find.widgetWithText(TextField, label), text);
      await t.pump();
    }

    Future<void> submit(WidgetTester t) async {
      await t.ensureVisible(find.byType(PrimaryButton));
      await t.pumpAndSettle();
      await t.tap(find.byType(PrimaryButton));
      await t.pumpAndSettle();
    }

    testWidgets('email sai định dạng -> báo lỗi tại chỗ, không gọi máy chủ', (tester) async {
      final api = FakeAuthApi();
      await tester.pumpWidget(await pumpApp(locale: 'en', api: api));
      await tester.pumpAndSettle();
      await fill(tester, 'Email', 'not-an-email');
      await fill(tester, 'Password', 'whatever');
      await submit(tester);
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('sai mật khẩu -> hiện thông báo lỗi, vẫn ở màn đăng nhập', (tester) async {
      await tester.pumpWidget(await pumpApp(locale: 'en'));
      await tester.pumpAndSettle();
      await fill(tester, 'Email', 'bad@x.com');
      await fill(tester, 'Password', 'wrong-password');
      await submit(tester);
      expect(find.text('Incorrect email or password.'), findsOneWidget);
      expect(find.byType(TextField), findsWidgets);
    });

    testWidgets('mất kết nối máy chủ -> báo lỗi mạng', (tester) async {
      await tester.pumpWidget(await pumpApp(locale: 'en'));
      await tester.pumpAndSettle();
      await fill(tester, 'Email', 'down@x.com');
      await fill(tester, 'Password', 'whatever1');
      await submit(tester);
      expect(find.textContaining("Can't reach the server"), findsOneWidget);
    });

    testWidgets('kho lưu token bị lỗi (web trên HTTP) -> đăng nhập vẫn thành công', (tester) async {
      await tester.pumpWidget(await pumpApp(locale: 'en', store: ThrowingTokenStore()));
      await tester.pumpAndSettle();
      await fill(tester, 'Email', 'a@x.com');
      await fill(tester, 'Password', 'whatever1');
      await submit(tester);
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('đăng nhập đúng -> vào Home và lưu refresh token', (tester) async {
      final store = MemoryTokenStore();
      await tester.pumpWidget(await pumpApp(locale: 'en', store: store));
      await tester.pumpAndSettle();
      await fill(tester, 'Email', 'a@x.com');
      await fill(tester, 'Password', 'whatever1');
      await submit(tester);
      expect(find.text('Home'), findsOneWidget);
      expect(store.token, 'refresh-1');
    });

    testWidgets('đăng ký đối tác -> gửi role=merchant, kiểm tra mật khẩu >= 8 ký tự', (tester) async {
      final api = FakeAuthApi();
      await tester.pumpWidget(await pumpApp(locale: 'en', api: api));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.storefront_outlined));
      await tester.pumpAndSettle();

      await fill(tester, 'Full name', 'Chu Quan');
      await fill(tester, 'Email', 'shop@x.com');
      await fill(tester, 'Password', 'short');
      await submit(tester);
      expect(find.text('Password must be at least 8 characters.'), findsOneWidget);
      expect(api.calls, isEmpty);

      await fill(tester, 'Password', 'long-enough-1');
      await submit(tester);
      expect(api.calls, ['register:shop@x.com:merchant']);
      expect(find.text('Overview'), findsOneWidget); // đối tác vào Merchant Portal, không vào Home du khách
      expect(find.text('Home'), findsNothing);
    });

    testWidgets('email đã đăng ký -> báo lỗi', (tester) async {
      await tester.pumpWidget(await pumpApp(locale: 'en'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();
      await fill(tester, 'Full name', 'A');
      await fill(tester, 'Email', 'taken@x.com');
      await fill(tester, 'Password', 'long-enough-1');
      await submit(tester);
      expect(find.text('An account with this email already exists.'), findsOneWidget);
    });

    testWidgets('mở lại app: phiên còn hạn -> vào thẳng Home, không hiện đăng nhập', (tester) async {
      await tester.pumpWidget(await pumpApp(locale: 'en', store: MemoryTokenStore('valid-refresh')));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('mở lại app: token hết hạn -> về đăng nhập và xoá token', (tester) async {
      final store = MemoryTokenStore('expired-refresh');
      await tester.pumpWidget(await pumpApp(locale: 'en', store: store));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsWidgets);
      expect(store.token, isNull);
    });

    testWidgets('đăng xuất -> về đăng nhập, xoá token, gọi logout trên máy chủ', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
      final api = FakeAuthApi();
      final store = MemoryTokenStore('valid-refresh');
      await tester.pumpWidget(await pumpApp(locale: 'en', api: api, store: store));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsWidgets);
      expect(store.token, isNull);
      expect(api.calls, contains('logout'));
    });
  });

  test('TripRequest tính số ngày và cờ trẻ nhỏ', () {
    final r = TripRequest(
      startDate: DateTime(2026, 12, 5),
      endDate: DateTime(2026, 12, 8),
      childrenAges: const [2, 10],
    );
    expect(r.numDays, 4);
    expect(r.hasToddler, isTrue);
    expect(r.toJson()['children'], [
      {'age': 2},
      {'age': 10},
    ]);
  });

  test('mock repository sinh đúng số ngày', () async {
    final it = await MockTripRepository().generate(TripRequest(
      startDate: DateTime(2026, 12, 5),
      endDate: DateTime(2026, 12, 7),
    ));
    expect(it.days.length, 3);
    expect(it.days.first.items.length, 4);
  });
}
