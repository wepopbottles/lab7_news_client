
class NewsArticle {
  final String title;
  final String description;
  final String imageUrl;
  final String url;
  final String source;
  final DateTime? publishedAt;

  NewsArticle({
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.url,
    required this.source,
    required this.publishedAt,
  });

  factory NewsArticle.fromJson(Map<String, dynamic> json) {
    final sourceData = json['source'] as Map<String, dynamic>?;

    return NewsArticle(
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      imageUrl: json['image'] ?? '',
      url: json['url'] ?? '',
      source: sourceData?['name'] ?? '',
      publishedAt: DateTime.tryParse(
        json['publishedAt'] ?? '',
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'image': imageUrl,
      'url': url,
      'source': {
        'name': source,
      },
      'publishedAt': publishedAt?.toIso8601String(),
    };
  }
}
