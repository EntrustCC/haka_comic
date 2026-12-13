import 'package:haka_comic/network/models.dart';

/// 分类页展示数据；isWeb 项继续显示，但标记为不可打开。
class CategoryDisplayItem {
  const CategoryDisplayItem({
    required this.title,
    required this.imageUrl,
    required this.cacheKey,
    required this.key,
    required this.enabled,
  });

  CategoryDisplayItem.fromCategory(Category category)
    : key = category.id ?? category.title,
      title = category.title,
      imageUrl = category.thumb.url,
      cacheKey = category.thumb.cacheKey,
      enabled = category.isWeb != true;

  final String title;
  final String key;
  final String imageUrl;
  final String cacheKey;
  final bool enabled;
}

/// visibleCategories 为空时显示全部；非空时只保留配置中的分类。
List<CategoryDisplayItem> visibleCategoryItems(
  List<Category> categories,
  List<String> visibleTitles,
) {
  final allowedTitles = visibleTitles.toSet();
  return [
    for (final category in categories)
      if (allowedTitles.isEmpty || allowedTitles.contains(category.title))
        CategoryDisplayItem.fromCategory(category),
  ];
}
