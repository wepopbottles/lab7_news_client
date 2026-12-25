import 'dart:async';
import 'dart:collection';

import 'package:flutter_test/flutter_test.dart';
import 'package:lab7_news_client/news_article.dart';
import 'package:lab7_news_client/news_category.dart';
import 'package:lab7_news_client/news_repository.dart';
import 'package:lab7_news_client/news_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

NewsArticle article(int id) => NewsArticle(
  title: 'Article $id',
  description: '',
  imageUrl: '',
  url: 'https://example.com/articles/$id',
  source: '',
  publishedAt: null,
);

class TestRepository implements NewsRepository {
  final requests = <({String category, String query, int page})>[];

  List<int> get requestedPages =>
      requests.map((request) => request.page).toList();
  final responses = Queue<Future<List<NewsArticle>> Function()>();

  void respondWith(List<NewsArticle> articles) {
    responses.add(() async => articles);
  }

  @override
  get apiClient => throw UnsupportedError('No network in these tests');

  @override
  Future<List<NewsArticle>> getNews({
    required String category,
    required String query,
    required int page,
  }) {
    requests.add((category: category, query: query, page: page));
    return responses.removeFirst()();
  }
}

class TestNewsState extends NewsState {
  TestNewsState(this._repository);

  final TestRepository _repository;

  @override
  TestRepository get repository => _repository;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TestRepository repository;
  late NewsState state;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = TestRepository();
    state = TestNewsState(repository);
  });
  tearDown(() => state.dispose());

  Future<void> loadFullFirstPage() async {
    repository.respondWith(List.generate(NewsState.pageSize, article));
    await state.loadNews();
  }

  test('first full page loads articles and advances to page two', () async {
    await loadFullFirstPage();

    expect(
      state.articles.map((item) => item.url),
      List.generate(NewsState.pageSize, (id) => article(id).url),
    );
    expect(state.hasMore, isTrue);
    expect(state.page, 2);
    expect(repository.requestedPages, [1]);
  });

  test('articles and favorites are exposed only for reading', () async {
    final first = article(1);
    final response = [first];
    repository.respondWith(response);
    await state.loadNews();

    expect(state.articles.clear, throwsUnsupportedError);
    response.clear();
    expect(state.articles, [first]);

    await state.toggleFavorite(first);
    expect(state.favorites, {first.url: first});
    expect(() => state.favorites.remove(first.url), throwsUnsupportedError);
    await state.toggleFavorite(first);
    expect(state.favorites, isEmpty);
  });

  test('refresh replaces articles and requests page one again', () async {
    await loadFullFirstPage();
    final updated = article(99);
    repository.respondWith([updated]);

    await state.loadNews(refresh: true);

    expect(repository.requestedPages, [1, 1]);
    expect(state.articles, [updated]);
    expect(state.hasMore, isFalse);
    expect(state.page, 2);
  });

  for (final loadMore in [false, true]) {
    final method = loadMore ? 'loadMore' : 'loadNews';
    test('$method appends only articles with new URLs', () async {
      await loadFullFirstPage();
      final existing = List<NewsArticle>.of(state.articles);
      final added = article(99);
      repository.respondWith([article(0), added, article(99)]);

      await (loadMore ? state.loadMore() : state.loadNews());

      expect(state.articles, [...existing, added]);
      expect(repository.requestedPages, [1, 2]);
      expect(state.page, 3);
      expect(state.hasMore, isFalse);
    });
  }

  test('hasMore uses response size even if every URL is a duplicate', () async {
    await loadFullFirstPage();
    final existing = List<NewsArticle>.of(state.articles);
    repository.respondWith(List.generate(NewsState.pageSize, article));

    await state.loadMore();

    expect(state.articles, existing);
    expect(state.hasMore, isTrue);
    expect(state.page, 3);
  });

  test('empty response stops pagination without advancing the page', () async {
    await loadFullFirstPage();
    final existing = List<NewsArticle>.of(state.articles);
    repository.respondWith([]);

    await state.loadMore();
    await state.loadMore();

    expect(state.articles, existing);
    expect(state.hasMore, isFalse);
    expect(state.page, 2);
    expect(repository.requestedPages, [1, 2]);
  });

  test('loadMore failure keeps the next page available for retry', () async {
    await loadFullFirstPage();
    final existing = List<NewsArticle>.of(state.articles);
    repository.responses.add(() async => throw StateError('request failed'));

    await state.loadMore();

    expect(state.errorMessage, contains('request failed'));
    expect(state.isLoadingMore, isFalse);
    expect(state.articles, existing);
    expect(state.hasMore, isTrue);
    expect(state.page, 2);

    final added = article(99);
    repository.respondWith([added]);
    await state.loadMore();

    expect(repository.requestedPages, [1, 2, 2]);
    expect(state.errorMessage, isNull);
    expect(state.articles, [...existing, added]);
  });

  test('pending first load blocks overlapping loads', () async {
    final response = Completer<List<NewsArticle>>();
    repository.responses.add(() => response.future);
    final pending = state.loadNews();
    expect(state.isLoading, isTrue);

    await state.loadMore();
    await state.loadNews();
    expect(repository.requestedPages, [1]);

    response.complete([]);
    await pending;
    expect(state.isLoading, isFalse);
    expect(state.hasMore, isFalse);
    expect(state.page, 1);
  });

  test('changing category replaces an in-flight first page', () async {
    final oldResponse = Completer<List<NewsArticle>>();
    repository.responses.add(() => oldResponse.future);
    final oldLoad = state.loadNews();

    final latest = article(99);
    repository.respondWith([latest]);
    await state.changeCategory(NewsCategory.technology);

    oldResponse.complete(List.generate(NewsState.pageSize, article));
    await oldLoad;

    expect(repository.requests, [
      (category: 'general', query: '', page: 1),
      (category: 'technology', query: '', page: 1),
    ]);
    expect(state.articles, [latest]);
    expect(state.page, 2);
    expect(state.hasMore, isFalse);
    expect(state.isLoading, isFalse);
  });

  test(
    'search discards an old pagination response while the search is pending',
    () async {
      await loadFullFirstPage();
      final oldResponse = Completer<List<NewsArticle>>();
      repository.responses.add(() => oldResponse.future);
      final oldLoad = state.loadMore();

      final searchResponse = Completer<List<NewsArticle>>();
      repository.responses.add(() => searchResponse.future);
      final search = state.searchNews('  flutter  ');

      oldResponse.complete([article(98)]);
      await oldLoad;

      expect(repository.requests.last, (
        category: 'general',
        query: 'flutter',
        page: 1,
      ));
      expect(state.articles, isEmpty);
      expect(state.page, 1);
      expect(state.isLoading, isTrue);
      expect(state.isLoadingMore, isFalse);

      final latest = article(99);
      searchResponse.complete([latest]);
      await search;
      expect(state.articles, [latest]);
      expect(state.isLoading, isFalse);
    },
  );

  test(
    'late error from an earlier search does not replace the latest result',
    () async {
      final oldResponse = Completer<List<NewsArticle>>();
      repository.responses.add(() => oldResponse.future);
      final oldSearch = state.searchNews('dart');

      final latest = article(99);
      repository.respondWith([latest]);
      await state.searchNews('flutter');

      oldResponse.completeError(StateError('old request failed'));
      await oldSearch;

      expect(repository.requests.map((request) => request.query), [
        'dart',
        'flutter',
      ]);
      expect(state.articles, [latest]);
      expect(state.errorMessage, isNull);
      expect(state.isLoading, isFalse);
    },
  );

  group('pagination request counts', () {
    test('an empty first page prevents a second request', () async {
      repository.respondWith([]);
      await state.loadNews();
      await state.loadMore();

      expect(repository.requestedPages, [1]);
      expect(state.page, 1);
      expect(state.articles, isEmpty);
    });

    test(
      'a short first page stops loadMore even after advancing the page',
      () async {
        repository.respondWith([article(1)]);
        await state.loadNews();
        await state.loadMore();

        expect(repository.requestedPages, [1]);
        expect(state.page, 2);
        expect(state.hasMore, isFalse);
      },
    );

    test('a refresh reopens pagination after the end of the feed', () async {
      repository.respondWith([]);
      await state.loadNews();
      repository.respondWith(List.generate(NewsState.pageSize, article));
      await state.loadNews(refresh: true);
      repository.respondWith([article(99)]);
      await state.loadMore();

      expect(repository.requestedPages, [1, 1, 2]);
      expect(state.articles.last.url, article(99).url);
      expect(state.hasMore, isFalse);
    });

    test(
      'pending loadMore blocks both another loadMore and a refresh',
      () async {
        await loadFullFirstPage();
        final response = Completer<List<NewsArticle>>();
        repository.responses.add(() => response.future);
        final pending = state.loadMore();

        await state.loadMore();
        await state.loadNews(refresh: true);
        expect(repository.requestedPages, [1, 2]);

        response.complete([article(99)]);
        await pending;
        expect(state.page, 3);
        expect(state.articles.last.url, article(99).url);
      },
    );

    test('a failed first request retries page one exactly once', () async {
      repository.responses.add(() async => throw StateError('offline'));
      await state.loadNews();
      expect(repository.requestedPages, [1]);
      expect(state.page, 1);
      expect(state.errorMessage, contains('offline'));

      repository.respondWith([article(99)]);
      await state.loadNews();

      expect(repository.requestedPages, [1, 1]);
      expect(state.articles.single.url, article(99).url);
      expect(state.errorMessage, isNull);
    });

    test(
      'deduplication of a full page does not skip the next request',
      () async {
        await loadFullFirstPage();
        repository.respondWith(List.generate(NewsState.pageSize, article));
        await state.loadMore();
        expect(state.articles, hasLength(NewsState.pageSize));

        repository.respondWith([article(99)]);
        await state.loadMore();

        expect(repository.requestedPages, [1, 2, 3]);
        expect(state.articles, hasLength(NewsState.pageSize + 1));
      },
    );

    test(
      'changing category resets pagination and uses the new category',
      () async {
        await loadFullFirstPage();
        repository.respondWith(
          List.generate(NewsState.pageSize, (id) => article(id + 100)),
        );
        await state.changeCategory(NewsCategory.technology);
        repository.respondWith([article(999)]);
        await state.loadMore();

        expect(repository.requests, [
          (category: 'general', query: '', page: 1),
          (category: 'technology', query: '', page: 1),
          (category: 'technology', query: '', page: 2),
        ]);
        expect(state.articles.first.url, article(100).url);
      },
    );

    test('a search keeps its trimmed query for the next page', () async {
      repository.respondWith(List.generate(NewsState.pageSize, article));
      await state.searchNews('  flutter  ');
      repository.respondWith([]);
      await state.loadMore();
      await state.loadMore();

      expect(repository.requests, [
        (category: 'general', query: 'flutter', page: 1),
        (category: 'general', query: 'flutter', page: 2),
      ]);
      expect(state.page, 2);
      expect(state.hasMore, isFalse);
    });
  });
}
