import 'package:danangtrip_app/core/api/api_client.dart';
import 'package:danangtrip_app/features/chat/chat_screen.dart';
import 'package:danangtrip_app/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('live chat renders Markdown headings, emphasis and lists', (tester) async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      handler.resolve(Response(
        requestOptions: request,
        data: {
          'answer': 'Cầu Rồng phun lửa lúc **21:00–21:15**.\n\n'
              '### Màn trình diễn\n\n'
              '1. **Phun lửa**\n'
              '2. *Phun nước*\n',
        },
      ));
    }));
    addTearDown(dio.close);

    await tester.pumpWidget(ProviderScope(
      overrides: [dioProvider.overrideWithValue(dio)],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChatScreen(),
      ),
    ));
    await tester.enterText(find.byType(TextField), 'Cầu Rồng phun lửa khi nào?');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();

    expect(find.text('Màn trình diễn', findRichText: true), findsOneWidget);
    expect(find.text('Phun nước', findRichText: true), findsOneWidget);
    expect(find.text('1.', findRichText: true), findsOneWidget);
    expect(find.textContaining('**', findRichText: true), findsNothing);
    expect(find.textContaining('###', findRichText: true), findsNothing);

    final paragraph = find.textContaining('21:00–21:15', findRichText: true);
    final rich = tester.widget<RichText>(paragraph);
    var bold = false;
    rich.text.visitChildren((span) {
      if (span is TextSpan && span.text == '21:00–21:15') {
        bold = span.style?.fontWeight == FontWeight.bold;
      }
      return true;
    });
    expect(bold, isTrue);
  });
}
