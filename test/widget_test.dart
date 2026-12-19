import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lab7_news_client/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('opens the news and favorites tabs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final client = MockClient(
      (_) async => http.Response('{"articles":[]}', 200),
    );

    await http.runWithClient(() async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Новости'), findsOneWidget);

      await tester.tap(find.text('Избранное'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Избранное'), findsOneWidget);
    }, () => client);
  });
}
