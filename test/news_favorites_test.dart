import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lab7_news_client/news_article.dart';
import 'package:lab7_news_client/news_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('favorites retain the existing key and JSON format', () async {
    const key = 'favorite_articles';
    final legacyArticle = {
      'title': 'Saved article',
      'description': 'Summary',
      'image': 'https://example.com/image.png',
      'url': 'https://example.com/saved',
      'source': {'name': 'News desk'},
      'publishedAt': '2026-01-01T00:00:00.000Z',
    };
    SharedPreferences.setMockInitialValues({
      key: jsonEncode([legacyArticle]),
    });

    final state = NewsState();
    addTearDown(state.dispose);
    await state.loadFavorites();
    final saved = state.favoriteArticles.single;
    expect(saved.toJson(), legacyArticle);

    final added = NewsArticle(
      title: 'Another article',
      description: '',
      imageUrl: '',
      url: 'https://example.com/another',
      source: '',
      publishedAt: null,
    );
    final prefs = await SharedPreferences.getInstance();
    await state.toggleFavorite(added);
    await prefs.reload();
    expect(jsonDecode(prefs.getString(key)!), [legacyArticle, added.toJson()]);

    await state.toggleFavorite(saved);
    await prefs.reload();
    expect(jsonDecode(prefs.getString(key)!), [added.toJson()]);

    final reloaded = NewsState();
    addTearDown(reloaded.dispose);
    await reloaded.loadFavorites();
    expect(reloaded.favoriteArticles.single.toJson(), added.toJson());
  });
}
