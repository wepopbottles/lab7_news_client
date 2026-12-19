import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lab7_news_client/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('selects a news category and switches between tabs', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final requestedCategories = <String?>[];
    final client = MockClient((request) async {
      requestedCategories.add(request.url.queryParameters['category']);
      return http.Response('{"articles":[]}', 200);
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Новости'), findsOneWidget);

      final worldChip = find.widgetWithText(ChoiceChip, 'Мир');
      expect(tester.widget<ChoiceChip>(worldChip).selected, isFalse);
      await tester.tap(worldChip);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(worldChip).selected, isTrue);
      expect(requestedCategories, ['general', 'world']);

      await tester.tap(find.text('Избранное'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Избранное'), findsOneWidget);

      await tester.tap(find.text('Новости'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Новости'), findsOneWidget);
      expect(tester.widget<ChoiceChip>(worldChip).selected, isTrue);
    }, () => client);
  });
}
