import 'dart:collection';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'news_article.dart';
import 'news_category.dart';
import 'news_repository.dart';

class NewsState extends ChangeNotifier {
  final NewsRepository repository = NewsRepository();

  List<NewsArticle> _articles = [];

  final Map<String, NewsArticle> _favorites = {};

  List<NewsArticle> get articles => UnmodifiableListView(_articles);
  Map<String, NewsArticle> get favorites => UnmodifiableMapView(_favorites);

  bool isLoading = false;
  bool isLoadingMore = false;
  bool hasMore = true;

  String? errorMessage;

  NewsCategory category = NewsCategory.general;
  String query = '';

  int page = 1;

  static const int pageSize = 10;

  NewsState() {
    loadFavorites();
  }

  List<NewsArticle> get favoriteArticles {
    return _favorites.values.toList();
  }

  bool isFavorite(NewsArticle article) {
    return _favorites.containsKey(article.url);
  }

  Future<void> loadNews({
    bool refresh = false,
  }) async {
    if (isLoading || isLoadingMore) {
      return;
    }

    if (refresh) {
      page = 1;
      hasMore = true;
    }

    isLoading = true;
    errorMessage = null;

    notifyListeners();

    try {
      final result = await repository.getNews(
        category: category.apiCode,
        query: query,
        page: page,
      );

      _applyPage(result, replaceArticles: refresh || page == 1);
    } catch (e) {
      errorMessage = e.toString();
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (isLoading || isLoadingMore || !hasMore) {
      return;
    }

    isLoadingMore = true;
    errorMessage = null;

    notifyListeners();

    try {
      final result = await repository.getNews(
        category: category.apiCode,
        query: query,
        page: page,
      );

      _applyPage(result, replaceArticles: false);
    } catch (e) {
      errorMessage = e.toString();
    }

    isLoadingMore = false;
    notifyListeners();
  }

  void _applyPage(List<NewsArticle> result, {required bool replaceArticles}) {
    if (replaceArticles) {
      _articles = List.of(result);
    } else {
      for (final article in result) {
        final alreadyExists = _articles.any((item) => item.url == article.url);

        if (!alreadyExists) {
          _articles.add(article);
        }
      }
    }

    hasMore = result.length == pageSize;

    if (result.isNotEmpty) {
      page++;
    }
  }

  Future<void> changeCategory(NewsCategory newCategory) async {
    category = newCategory;
    query = '';

    await loadNews(refresh: true);
  }

  Future<void> searchNews(String newQuery) async {
    query = newQuery.trim();

    await loadNews(refresh: true);
  }

  Future<void> toggleFavorite(NewsArticle article) async {
    if (_favorites.containsKey(article.url)) {
      _favorites.remove(article.url);
    } else {
      _favorites[article.url] = article;
    }

    final prefs = await SharedPreferences.getInstance();

    final savedArticles = _favorites.values.map((article) {
      return article.toJson();
    }).toList();

    await prefs.setString(
      'favorite_articles',
      jsonEncode(savedArticles),
    );

    notifyListeners();
  }

  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();

    final savedData = prefs.getString('favorite_articles');

    if (savedData == null) {
      return;
    }

    final List savedArticles = jsonDecode(savedData);

    for (final item in savedArticles) {
      final article = NewsArticle.fromJson(item);

      _favorites[article.url] = article;
    }

    notifyListeners();
  }
}
