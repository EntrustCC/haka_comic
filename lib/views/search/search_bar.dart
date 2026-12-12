import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoSearchTextField, CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/views/search/filter_panel.dart';
import 'package:haka_comic/utils/extension.dart';

AppBar comicSearchBar(
  BuildContext context, {
  required TextEditingController controller,
  required ComicSortType sort,
  required Set<String> categories,
  required ValueChanged<String> onSubmitted,
  required ComicFilterCallback onFilter,
  bool autofocus = false,
}) {
  final filtered = sort != ComicSortType.dd || categories.isNotEmpty;
  final size = MediaQuery.textScalerOf(context).scale(17);
  return AppBar(
    toolbarHeight: 38 + size * 1.4,
    titleSpacing: 0,
    title: CupertinoSearchTextField(
      controller: controller,
      autofocus: autofocus,
      autocorrect: false,
      placeholder: '搜索漫画',
      onSubmitted: onSubmitted,
    ),
    actions: [
      IconButton(
        tooltip: filtered
            ? '筛选，${sort.title}，已选 ${categories.length} 个分类'
            : '筛选',
        color: context.colorScheme.primary,
        icon: Icon(
          filtered
              ? CupertinoIcons.line_horizontal_3_decrease_circle_fill
              : CupertinoIcons.line_horizontal_3_decrease_circle,
        ),
        onPressed: () {
          FocusScope.of(context).unfocus();
          showComicFilter(
            context,
            sort: sort,
            categories: categories,
            onFilter: onFilter,
          );
        },
      ),
    ],
  );
}
