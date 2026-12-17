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
        category: category,
        query: query,
        page: page,
      );

      if (refresh || page == 1) {
        articles = result;
      } else {
        for (final article in result) {
          final alreadyExists = articles.any(
            (item) => item.url == article.url,
          );

          if (!alreadyExists) {
            articles.add(article);
          }
        }
      }

      hasMore = result.length == pageSize;

      if (result.isNotEmpty) {
        page++;
      }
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
        category: category,
        query: query,
        page: page,
      );

      for (final article in result) {
        final alreadyExists = articles.any(
          (item) => item.url == article.url,
        );

        if (!alreadyExists) {
          articles.add(article);
        }
      }

      hasMore = result.length == pageSize;

      if (result.isNotEmpty) {
        page++;
      }
    } catch (e) {
      errorMessage = e.toString();
    }

    isLoadingMore = false;
    notifyListeners();
  }

  Future<void> changeCategory(String newCategory) async {
    category = newCategory;
    query = '';

    await loadNews(refresh: true);
  }

  Future<void> searchNews(String newQuery) async {
    query = newQuery.trim();

    await loadNews(refresh: true);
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
