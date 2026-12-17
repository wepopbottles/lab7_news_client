import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'news_article.dart';

class NewsCard extends StatelessWidget {
  final NewsArticle article;
  final bool isFavorite;
  final bool featured;
  final VoidCallback onFavoritePressed;

  const NewsCard({
    super.key,
    required this.article,
    required this.isFavorite,
    required this.onFavoritePressed,
    this.featured = false,
  });

  String getDate() {
    if (article.publishedAt == null) {
      return '';
    }

    final date = article.publishedAt!;

    return '${date.day}.${date.month}.${date.year}';
  }

  Future<void> openArticle() async {
    final uri = Uri.tryParse(article.url);

    if (uri == null) {
      return;
    }

    if (!uri.hasScheme) {
      return;
    }

    await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: openArticle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (featured)
              Image.network(
                article.imageUrl,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 200,
                    color: Colors.grey.shade300,
                    child: const Center(
                      child: Icon(Icons.image),
                    ),
                  );
                },
              ),

            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!featured)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: article.imageUrl.isNotEmpty
                          ? Image.network(
                              article.imageUrl,
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (context, error, stackTrace) {
                                return Container(
                                  width: 100,
                                  height: 100,
                                  color: Colors.grey.shade300,
                                  child: const Icon(
                                    Icons.image,
                                  ),
                                );
                              },
                            )
                          : Container(
                              width: 100,
                              height: 100,
                              color: Colors.grey.shade300,
                              child: const Icon(Icons.image),
                            ),
                    ),

                  if (!featured)
                    const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          article.title,
                          maxLines: featured ? 4 : 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          article.description,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),

                        const SizedBox(height: 8),

                        Text(
                          '${article.source} • ${getDate()}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  IconButton(
                    onPressed: onFavoritePressed,
                    icon: Icon(
                      isFavorite
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: isFavorite ? Colors.red : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
