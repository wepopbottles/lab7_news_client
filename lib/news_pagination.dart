import 'dart:collection';

import 'news_article.dart';

const newsPageSize = 10;

class NewsPagination {
  List<NewsArticle> _articles = [];
  int _nextPage = 1;
  bool _hasMore = true;

  List<NewsArticle> get articles => UnmodifiableListView(_articles);
  int get nextPage => _nextPage;
  bool get hasMore => _hasMore;
  bool get isFirstPage => _nextPage == 1;

  void reset({bool clearArticles = false}) {
    _nextPage = 1;
    _hasMore = true;
    if (clearArticles) _articles = [];
  }

  void applyPage(List<NewsArticle> result, {required bool replaceArticles}) {
    if (replaceArticles) {
      _articles = List.of(result);
    } else {
      final knownUrls = _articles.map((article) => article.url).toSet();
      for (final article in result) {
        if (knownUrls.add(article.url)) {
          _articles.add(article);
        }
      }
    }

    _hasMore = result.length == newsPageSize;
    if (result.isNotEmpty) {
      _nextPage++;
    }
  }
}
