import 'package:flutter/material.dart';
import 'news_article.dart';
import 'news_category.dart';
import 'news_state.dart';
import 'news_card.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

enum _NewsTab {
  news('Новости', Icons.article),
  favorites('Избранное', Icons.favorite);

  const _NewsTab(this.label, this.icon);

  final String label;
  final IconData icon;
}

class _NewsScreenState extends State<NewsScreen> {
  static const double _loadMoreThreshold = 300;

  late NewsState newsState;

  final ScrollController scrollController = ScrollController();
  final TextEditingController searchController =
      TextEditingController();

  _NewsTab selectedTab = _NewsTab.news;

  @override
  void initState() {
    super.initState();

    newsState = NewsState();

    newsState.loadNews();

    scrollController.addListener(() {
      if (!scrollController.hasClients) {
        return;
      }

      if (selectedTab != _NewsTab.news) {
        return;
      }

      if (scrollController.position.pixels >=
          scrollController.position.maxScrollExtent - _loadMoreThreshold) {
        newsState.loadMore();
      }
    });
  }

  @override
  void dispose() {
    scrollController.dispose();
    searchController.dispose();
    newsState.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: newsState,
      builder: (context, child) {
        return Scaffold(
          appBar: AppBar(
            title: Text(selectedTab.label),
          ),

          body: selectedTab == _NewsTab.news
              ? buildNewsPage()
              : buildFavoritesPage(),

          bottomNavigationBar: BottomNavigationBar(
            currentIndex: selectedTab.index,
            onTap: (index) {
              setState(() {
                selectedTab = _NewsTab.values[index];
              });
            },
            items: [
              for (final tab in _NewsTab.values)
                BottomNavigationBarItem(
                  icon: Icon(tab.icon),
                  label: tab.label,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget buildNewsPage() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (value) {
              newsState.searchNews(value);
            },
            decoration: InputDecoration(
              hintText: 'Поиск новостей',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  searchController.clear();
                  newsState.searchNews('');
                },
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),

        SizedBox(
          height: 45,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: NewsCategory.values.map((category) {
              final isSelected = newsState.category == category;

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                ),
                child: ChoiceChip(
                  label: Text(category.label),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) {
                      searchController.clear();

                      newsState.changeCategory(category);
                    }
                  },
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 8),

        Expanded(
          child: buildNewsList(),
        ),
      ],
    );
  }

  Widget buildNewsList() {
    if (newsState.isLoading && newsState.articles.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (newsState.articles.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 100),

          Center(
            child: Text(
              newsState.errorMessage ??
                  'Новости не найдены',
              textAlign: TextAlign.center,
            ),
          ),

          const SizedBox(height: 20),

          Center(
            child: ElevatedButton(
              onPressed: () {
                newsState.loadNews(refresh: true);
              },
              child: const Text('Повторить'),
            ),
          ),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: () {
        return newsState.loadNews(refresh: true);
      },
      child: ListView.builder(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: newsState.articles.length +
            (newsState.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == newsState.articles.length) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          final article = newsState.articles[index];

          return NewsCard(
            article: article,
            featured: index == 0,
            isFavorite: newsState.isFavorite(article),
            onFavoritePressed: () {
              newsState.toggleFavorite(article);
            },
          );
        },
      ),
    );
  }

  Widget buildFavoritesPage() {
    final List<NewsArticle> articles =
        newsState.favoriteArticles;

    if (articles.isEmpty) {
      return const Center(
        child: Text('В избранном пока нет новостей'),
      );
    }

    return ListView.builder(
      itemCount: articles.length,
      itemBuilder: (context, index) {
        final article = articles[index];

        return NewsCard(
          article: article,
          isFavorite: true,
          onFavoritePressed: () {
            newsState.toggleFavorite(article);
          },
        );
      },
    );
  }
}
