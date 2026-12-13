import 'package:cupertino_ui/cupertino_ui.dart';

enum CategoryShortcut {
  rank(title: '排行榜', icon: CupertinoIcons.chart_bar_alt_fill, route: '/rank'),
  comments(
    title: '留言板',
    icon: CupertinoIcons.chat_bubble_2_fill,
    route: '/comments/5822a6e3ad7ede654696e482',
  ),
  latest(title: '最近更新', icon: CupertinoIcons.clock_fill, route: '/comics'),
  random(title: '随机本子', icon: CupertinoIcons.shuffle, route: '/random');

  const CategoryShortcut({
    required this.title,
    required this.icon,
    required this.route,
  });

  final String title;
  final IconData icon;
  final String route;
}

/// “显示的分类”同时控制快捷入口，保持原有筛选含义。
List<CategoryShortcut> visibleCategoryShortcuts(List<String> visibleTitles) {
  if (visibleTitles.isEmpty) return CategoryShortcut.values;
  final allowedTitles = visibleTitles.toSet();
  return CategoryShortcut.values
      .where((shortcut) => allowedTitles.contains(shortcut.title))
      .toList(growable: false);
}

/// 分类标题沿用原 /comics?c=分类名 路由。
String categoryComicsRoute(String title) {
  return Uri(
    path: '/comics',
    queryParameters: <String, String>{'c': title},
  ).toString();
}
