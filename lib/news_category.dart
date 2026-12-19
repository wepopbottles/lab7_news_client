enum NewsCategory {
  general('general', 'Все'),
  world('world', 'Мир'),
  nation('nation', 'Россия'),
  business('business', 'Бизнес'),
  technology('technology', 'Технологии'),
  sports('sports', 'Спорт'),
  science('science', 'Наука'),
  health('health', 'Здоровье');

  const NewsCategory(this.apiCode, this.label);

  final String apiCode;
  final String label;
}
