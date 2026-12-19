import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'news_article.dart';

class FavoritesStorage {
  const FavoritesStorage();

  static const _key = 'favorite_articles';

  Future<List<NewsArticle>?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedData = prefs.getString(_key);
    if (savedData == null) {
      return null;
    }

    final savedArticles = jsonDecode(savedData) as List<dynamic>;
    return savedArticles
        .cast<Map<String, dynamic>>()
        .map(NewsArticle.fromJson)
        .toList();
  }

  Future<void> save(Iterable<NewsArticle> articles) async {
    final prefs = await SharedPreferences.getInstance();
    final savedArticles = articles.map((article) => article.toJson()).toList();
    await prefs.setString(_key, jsonEncode(savedArticles));
  }
}
