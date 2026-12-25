# Клиент новостей

> **Лабораторная работа по дисциплине «Рефакторинг программного обеспечения»**

## Описание проекта

Flutter-приложение загружает новости из GNews, показывает ленту с категориями, ищет статьи по запросу и подгружает страницы при прокрутке. Статьи можно сохранить в избранном и открыть во внешнем браузере.

**Цель работы** — восстановить исходную архитектуру, выявить запахи кода и проверить поведение приложения до и после рефакторинга.

## Диаграммы классов

### Было

Диаграмма показывает все восемь классов приложения из `lib/` на первом коммите `241b9b9` и основные связи между ними.

```mermaid
classDiagram
    direction TB
    class MyApp
    class NewsScreen
    class NewsScreenState["_NewsScreenState"]
    class NewsCard
    class NewsState
    class NewsRepository
    class NewsApiClient
    class NewsArticle

    MyApp ..> NewsScreen
    NewsScreen ..> NewsScreenState
    NewsScreenState *-- NewsState
    NewsScreenState ..> NewsCard
    NewsState *-- NewsRepository
    NewsState --> NewsArticle
    NewsRepository *-- NewsApiClient
    NewsApiClient ..> NewsArticle
    NewsCard --> NewsArticle
```

`main()` запускает `MyApp`. Экран передаёт выбранную категорию, запрос и команды загрузки в `NewsState` и показывает статьи через `NewsCard`. Репозиторий делегирует запрос API-клиенту, который преобразует ответ GNews в объекты `NewsArticle`. Состояние также читает и сохраняет избранное через `SharedPreferences`.

[Исходники диаграммы](https://github.com/wepopbottles/lab7_news_client/tree/241b9b9e1f998b69d038721603a4c1851616f18f/lib)

### Стало

Диаграмма показывает все десять классов, два перечисления и общий размер страницы по коду из `lib/` на коммите `285233d` ветки `final/refactored`.

```mermaid
classDiagram
    direction TB
    class MyApp
    class NewsScreen
    class NewsScreenState["_NewsScreenState"]
    class NewsCard
    class NewsState {
        -int _feedGeneration
        -_loadPage()
    }
    class NewsRepository
    class NewsApiClient
    class NewsArticle
    class FavoritesStorage
    class NewsCategory {
        <<enumeration>>
    }
    class NewsTab["_NewsTab"] {
        <<enumeration>>
    }
    class NewsPagination {
        +reset()
        +applyPage()
    }
    class PaginationSettings["news_pagination.dart"] {
        newsPageSize
    }

    MyApp ..> NewsScreen
    NewsScreen ..> NewsScreenState
    NewsScreenState *-- NewsState
    NewsScreenState ..> NewsCard
    NewsScreenState --> NewsTab
    NewsScreenState ..> NewsCategory
    NewsCard --> NewsArticle
    NewsState --> NewsCategory
    NewsState --> NewsArticle
    NewsState *-- FavoritesStorage
    NewsState *-- NewsRepository
    NewsState *-- NewsPagination : правила пагинации
    NewsPagination --> NewsArticle
    NewsPagination ..> PaginationSettings
    NewsRepository *-- NewsApiClient
    NewsApiClient ..> PaginationSettings
    NewsApiClient ..> NewsArticle
    FavoritesStorage ..> NewsArticle
```

Экран использует типизированные вкладки и категории. `NewsState` управляет запросами и передаёт полученные страницы в `NewsPagination`. Этот класс хранит статьи и номер следующей страницы, убирает дубли по URL при догрузке и определяет конец ленты. Избранное хранится через `FavoritesStorage`. При смене фильтра состояние сразу запрашивает первую страницу. Номер поколения ленты позволяет игнорировать запоздалые ответы и ошибки. Клиент GNews и `NewsPagination` используют общую константу `newsPageSize`.

[Исходники после рефакторинга](https://github.com/wepopbottles/lab7_news_client/tree/285233d0dd0e97f274e425aa4d881dc66eb1b985/lib)

## Запахи кода в исходной версии

Каждая строка соответствует одному будущему Issue. Несколько проявлений одного запаха можно показать в отдельных блоках кода до и после.

| № | Запах | Где проявляется и что можно изменить |
| --- | --- | --- |
| 1 | Повторяющийся код | `NewsState.loadNews()` и `loadMore()` повторяют загрузку страницы, добавление статей без дублей по URL и обновление признака продолжения и номера страницы. Вынести общую обработку страницы, сохранив условия замены и дополнения ленты. |
| 2 | Одержимость элементарными типами | В `_NewsScreenState` категории представлены картами с ключами `name` и `value`, а вкладки определяются числовым индексом. Ввести тип категории с подписью и кодом для GNews, а индекс вкладки преобразовывать в типизированное значение на границе виджета. |
| 3 | Нарушение инкапсуляции | Публичные `NewsState.articles` и `favorites` можно заменить или изменить в обход уведомлений экрана и сохранения избранного. Сделать коллекции приватными и предоставить доступ для чтения. |
| 4 | Смешение обязанностей | `NewsState` управляет загрузкой и фильтрами и одновременно кодирует избранные статьи в JSON и пишет их в `SharedPreferences`. Вынести хранение, сохранив ключ `favorite_articles` и формат записи. |
| 5 | Длинный метод | `NewsCard.build()` собирает большое изображение, миниатюру, текст и действия внутри одного дерева виджетов. Выделить именованные методы для частей карточки. |
| 6 | Магические числа | `NewsApiClient.fetchNews()` передаёт `max: '10'`, а `NewsState.pageSize` отдельно задаёт ожидаемый размер страницы. Задать размер в одном месте. Порог догрузки в `300` пикселей в `_NewsScreenState.initState()` выразить именованной константой. |

В первом коммите есть отдельный дефект: при смене категории или запроса во время загрузки новый запрос может быть пропущен, а экран покажет статьи по старому фильтру. В истории `main` уже есть [исправление устаревшей выдачи](https://github.com/wepopbottles/lab7_news_client/commit/79d9a991cb7fc22134982c1b94276452ce3c14c5) и [выделение обработки страницы из предыдущего цикла](https://github.com/wepopbottles/lab7_news_client/commit/9f94bef78177bdd228bf60d88cd101ece138242f).

## Инструкция по запуску

Нужен Flutter SDK с Dart 3.13.7 или совместимой версией Dart 3, устройство или эмулятор и доступ к GNews. Для запросов приложению нужен ключ GNews.

```bash
flutter pub get
flutter run
```

### Проверка

```bash
flutter test
flutter analyze
```
