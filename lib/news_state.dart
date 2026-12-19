import 'dart:collection';
import 'package:flutter/material.dart';

import 'favorites_storage.dart';
import 'news_article.dart';
import 'news_category.dart';
import 'news_pagination.dart';
import 'news_repository.dart';

class NewsState extends ChangeNotifier {
  final NewsRepository repository = NewsRepository();

  final _favoritesStorage = const FavoritesStorage();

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
  int _feedGeneration = 0;

  static const int pageSize = newsPageSize;

  NewsState() {
    loadFavorites();
  }

  List<NewsArticle> get favoriteArticles {
    return _favorites.values.toList();
  }

  bool isFavorite(NewsArticle article) {
    return _favorites.containsKey(article.url);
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
        category: request.category.apiCode,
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

    await _reloadForNewFilter();
  }

  Future<void> searchNews(String newQuery) async {
    query = newQuery.trim();

    await _reloadForNewFilter();
  }

  Future<void> _reloadForNewFilter() {
    _feedGeneration++;
    _articles = [];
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
    if (_favorites.containsKey(article.url)) {
      _favorites.remove(article.url);
    } else {
      _favorites[article.url] = article;
    }

    await _favoritesStorage.save(_favorites.values);

    notifyListeners();
  }

  Future<void> loadFavorites() async {
    final savedArticles = await _favoritesStorage.load();
    if (savedArticles == null) {
      return;
    }

    for (final article in savedArticles) {
      _favorites[article.url] = article;
    }

    notifyListeners();
  }
}
