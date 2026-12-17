import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'news_article.dart';
import 'news_repository.dart';

class NewsState extends ChangeNotifier {
  final NewsRepository repository = NewsRepository();

  List<NewsArticle> articles = [];

  Map<String, NewsArticle> favorites = {};

  bool isLoading = false;
  bool isLoadingMore = false;
  bool hasMore = true;

  String? errorMessage;

  String category = 'general';
  String query = '';

  int page = 1;
  int _feedGeneration = 0;

  static const int pageSize = 10;

  NewsState() {
    loadFavorites();
  }

  List<NewsArticle> get favoriteArticles {
    return favorites.values.toList();
  }

  bool isFavorite(NewsArticle article) {
    return favorites.containsKey(article.url);
  }

  Future<void> loadNews({bool refresh = false}) async {
    if (isLoading || isLoadingMore) {
      return;
    }

    if (refresh) {
      page = 1;
      hasMore = true;
    }

    await _loadPage(replaceArticles: refresh || page == 1);
  }

  Future<void> loadMore() async {
    if (isLoading || isLoadingMore || !hasMore) {
      return;
    }

    await _loadPage(replaceArticles: false, loadMore: true);
  }

  Future<void> _loadPage({
    required bool replaceArticles,
    bool loadMore = false,
  }) async {
    final generation = _feedGeneration;
    final request = (category: category, query: query, page: page);

    isLoading = !loadMore;
    isLoadingMore = loadMore;
    errorMessage = null;
    notifyListeners();

    try {
      final result = await repository.getNews(
        category: request.category,
        query: request.query,
        page: request.page,
      );

      if (generation != _feedGeneration) return;
      _applyPage(result, replaceArticles: replaceArticles);
    } catch (e) {
      if (generation != _feedGeneration) return;
      errorMessage = e.toString();
    }

    isLoading = false;
    isLoadingMore = false;
    notifyListeners();
  }

  void _applyPage(List<NewsArticle> result, {required bool replaceArticles}) {
    if (replaceArticles) {
      articles = result;
    } else {
      for (final article in result) {
        final alreadyExists = articles.any((item) => item.url == article.url);

        if (!alreadyExists) {
          articles.add(article);
        }
      }
    }

    hasMore = result.length == pageSize;

    if (result.isNotEmpty) {
      page++;
    }
  }

  Future<void> changeCategory(String newCategory) async {
    category = newCategory;
    query = '';

    await _reloadForNewFilter();
  }

  Future<void> searchNews(String newQuery) async {
    query = newQuery.trim();

    await _reloadForNewFilter();
  }

  Future<void> _reloadForNewFilter() {
    _feedGeneration++;
    articles = [];
    isLoading = false;
    isLoadingMore = false;
    return loadNews(refresh: true);
  }

  @override
  void dispose() {
    _feedGeneration++;
    super.dispose();
  }

  Future<void> toggleFavorite(NewsArticle article) async {
    if (favorites.containsKey(article.url)) {
      favorites.remove(article.url);
    } else {
      favorites[article.url] = article;
    }

    final prefs = await SharedPreferences.getInstance();

    final savedArticles = favorites.values.map((article) {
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

      favorites[article.url] = article;
    }

    notifyListeners();
  }
}
