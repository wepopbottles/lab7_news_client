import 'news_article.dart';
import 'news_api_client.dart';

class NewsRepository {
  final NewsApiClient apiClient = NewsApiClient();

  Future<List<NewsArticle>> getNews({
    required String category,
    required String query,
    required int page,
  }) {
    return apiClient.fetchNews(
      category: category,
      query: query,
      page: page,
    );
  }
}
