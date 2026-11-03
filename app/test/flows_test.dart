// Kiểm thử các luồng demo chính từ giao diện: thích ứng thời tiết, sửa lịch, đặt vé, ngân sách, đối tác, chat, tìm kiếm.
import 'package:danangtrip_app/data/trip_engine.dart';
import 'package:danangtrip_app/shared/models/trip_request.dart';
import 'package:danangtrip_app/shared/widgets/app_button.dart';
import 'package:danangtrip_app/shared/widgets/photo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Chuyến đi mẫu 3 ngày, bắt đầu thứ Hai 7/12/2026 (không phải cuối tuần), có trẻ nhỏ.
final _trip = generateItinerary(
  TripRequest(adults: 2, childrenAges: const [4], interests: const {'food', 'beach', 'culture'}, budgetTotal: 20000000, startDate: DateTime(2026, 12, 7), endDate: DateTime(2026, 12, 9)),
  id: 'seed',
);

void setPhone(WidgetTester t, {double height = 844}) {
  t.view.physicalSize = Size(390 * 2, height * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

Future<void> open(WidgetTester t, {List<dynamic> trips = const [], String locale = 'en', double height = 844}) async {
  setPhone(t, height: height);
  await t.pumpWidget(await pumpApp(locale: locale, store: MemoryTokenStore('valid-refresh'), trips: List.from(trips)));
  await t.pumpAndSettle();
}

Future<void> tapText(WidgetTester t, String text, {bool scroll = true}) async {
  final f = find.text(text);
  if (scroll) {
    await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await t.pumpAndSettle();
  }
  await t.tap(f.first);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('tìm kiếm không dấu: "mi quang" ra Mì Quảng, mở được chi tiết', (tester) async {
    await open(tester);
    await tester.tap(find.text('Search places…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'mi quang');
    await tester.pumpAndSettle();
    expect(find.text('Ba Mua Mi Quang'), findsOneWidget);
    await tester.tap(find.text('Ba Mua Mi Quang'));
    await tester.pumpAndSettle();
    expect(find.text('15% off your lunch'), findsOneWidget); // voucher của quán
  });

  testWidgets('nhận voucher -> xuất hiện trong ví', (tester) async {
    await open(tester);
    await tester.tap(find.text('Search places…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'mi quang');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ba Mua Mi Quang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Claim'));
    await tester.pumpAndSettle();
    expect(find.text('In wallet'), findsOneWidget);
  });

  testWidgets('chi tiết địa điểm chưa có chuyến đi -> mời tạo chuyến đi', (tester) async {
    await open(tester);
    await tester.tap(find.text('Search places…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'cham');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Museum of Cham Sculpture'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Add to trip'));
    await tester.pumpAndSettle();
    expect(find.text('You have no trips yet'), findsOneWidget);
  });

  testWidgets('mưa lớn: agent đề xuất đổi điểm ngoài trời, áp dụng thì lịch đổi và có thể hoàn tác', (tester) async {
    await open(tester, trips: [_trip]);
    await tester.tap(find.byIcon(Icons.luggage_outlined)); // tab Trip
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Da Nang ·').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Heavy rain expected'), findsNothing);

    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demo: simulate heavy rain'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Heavy rain expected on Day 1'), findsOneWidget);
    expect(find.text('AI'), findsWidgets);

    await tester.tap(find.text('Apply changes'));
    await tester.pumpAndSettle();
    expect(find.text('Itinerary updated'), findsOneWidget);
    expect(find.textContaining('Heavy rain expected'), findsNothing);

    // hoàn tác từ snackbar
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Heavy rain expected on Day 1'), findsOneWidget);
  });

  testWidgets('sửa lịch: bật chế độ sửa, ghim và xoá một điểm rồi hoàn tác', (tester) async {
    await open(tester, trips: [_trip], height: 2200);
    await tester.tap(find.byIcon(Icons.luggage_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Da Nang ·').first);
    await tester.pumpAndSettle();
    final before = _trip.days.first.items.length;

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.drag_indicator_rounded), findsNWidgets(before));

    await tester.tap(find.byIcon(Icons.lock_open_rounded).first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.lock_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline_rounded).last);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.drag_indicator_rounded), findsNWidgets(before - 1));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.drag_indicator_rounded), findsNWidgets(before));
  });

  testWidgets('nhờ AI thay điểm: gợi ý phương án và áp dụng', (tester) async {
    await open(tester, trips: [_trip], height: 2200);
    await tester.tap(find.byIcon(Icons.luggage_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Da Nang ·').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.auto_awesome_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Something similar'));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(find.text('Use'), findsWidgets);
    await tester.tap(find.text('Use').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Replaced with'), findsOneWidget);
  });

  testWidgets('ngân sách: thêm chi tiêu, quét hoá đơn mô phỏng và xoá', (tester) async {
    await open(tester, trips: [_trip]);
    await tester.tap(find.byIcon(Icons.luggage_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Da Nang ·').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Budget'));
    await tester.pumpAndSettle();
    expect(find.text('No expenses logged yet. Add one, or scan a receipt.'), findsOneWidget);

    await tester.tap(find.text('Add expense').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scan a receipt'));
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pumpAndSettle();
    expect(find.textContaining('92% confident'), findsOneWidget);
    await tester.tap(find.text('Save expense'));
    await tester.pumpAndSettle();
    expect(find.text('Hải Sản Bé Mặn'), findsOneWidget);
    expect(find.text('scanned', skipOffstage: false), findsNothing); // nhãn nằm trong dòng phụ
    expect(find.textContaining('scanned'), findsOneWidget);
  });

  testWidgets('đặt vé Bà Nà: chọn ngày/giờ/số vé, thanh toán giả lập, nhận vé QR và thấy trong ví', (tester) async {
    await open(tester);
    await tester.tap(find.text('Search places…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ba na');
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Ba Na Hills'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book ticket'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a date'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_rounded).last); // thêm 1 trẻ em
    await tester.pumpAndSettle();
    expect(find.textContaining('2,800,000'), findsWidgets); // 2 người lớn + 1 trẻ em

    await tester.tap(find.byType(PrimaryButton).last);
    await tester.pumpAndSettle();
    expect(find.text('Payment'), findsOneWidget);
    await tester.tap(find.byType(PrimaryButton).last);
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pumpAndSettle();
    expect(find.text('Booking confirmed'), findsOneWidget);
    expect(find.textContaining('DNTRIP-ba-na-'), findsOneWidget); // mã QR

    await tester.tap(find.text('View all tickets'));
    await tester.pumpAndSettle();
    expect(find.text('Tickets (1)'), findsOneWidget);
  });

  testWidgets('chat: hỏi về chùa -> trả lời có nguồn và gợi ý địa điểm; hỏi ngoài kiến thức -> không bịa', (tester) async {
    await open(tester);
    await tapText(tester, 'Local guide');
    await tester.tap(find.text('What should I wear to a pagoda?'));
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();
    expect(find.textContaining('cover your shoulders'), findsOneWidget);
    expect(find.textContaining('Source:'), findsOneWidget);
    expect(find.text('Linh Ung Pagoda'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'who won the world cup');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();
    expect(find.textContaining("don't have reliable information"), findsOneWidget);
  });

  testWidgets('wizard: mô tả bằng lời -> AI hiểu và điền sẵn các trường', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.add_rounded).first); // nút + giữa thanh điều hướng
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '2 adults + 1 toddler, 4 days, 15M, seafood and beaches, avoid long walks');
    await tester.tap(find.text('Fill in for me'));
    await tester.pumpAndSettle();
    expect(find.text('I understood:'), findsOneWidget);
    expect(find.textContaining('4 days'), findsWidgets);
    expect(find.textContaining('1 children'), findsOneWidget);
  });

  testWidgets('đối tác: gửi địa điểm -> chờ duyệt -> admin duyệt (giả lập) -> hiện cho du khách', (tester) async {
    setPhone(tester, height: 2400);
    final api = FakeAuthApi();
    await tester.pumpWidget(await pumpApp(locale: 'en', api: api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.storefront_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Full name'), 'Chu Quan');
    await tester.enterText(find.widgetWithText(TextField, 'Email'), 'shop@x.com');
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'long-enough-1');
    await tester.ensureVisible(find.byType(PrimaryButton));
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(find.text('Overview'), findsOneWidget);
    expect(find.textContaining('Trusted Local badge active'), findsOneWidget); // có sẵn 1 địa điểm đã duyệt

    await tester.tap(find.text('My places'));
    await tester.pumpAndSettle();
    expect(find.text('In review'), findsOneWidget); // Cà phê Cộng đang chờ duyệt
    await tester.tap(find.text('Add a place'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Place name'), 'Bánh Mì Bà Lan');
    await tester.enterText(find.widgetWithText(TextField, 'Address / area'), 'Hải Châu');
    // chưa chọn ảnh -> nút bị khoá
    expect(tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed, isNull);
    await tester.tap(find.byType(Photo).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(find.text('Submitted for review'), findsOneWidget);
    expect(find.text('Bánh Mì Bà Lan'), findsOneWidget);
    expect(find.text('In review'), findsWidgets);

    // admin duyệt (giả lập) -> chuyển sang "Live"
    final before = find.text('Live').evaluate().length;
    await tester.tap(find.text('Demo: simulate admin approval').first);
    await tester.pumpAndSettle();
    expect(find.text('Live').evaluate().length, before + 1);
  });
}
