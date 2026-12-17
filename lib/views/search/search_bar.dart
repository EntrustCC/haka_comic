import 'dart:io';

import 'package:cc_comic/widgets/ios/ios_glass_button.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoSearchTextField, CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/views/search/filter_panel.dart';
import 'package:cc_comic/utils/extension.dart';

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
  final label = filtered
      ? '筛选，${sort.title}，已选 ${categories.length} 个分类'
      : '筛选';
  void openFilter() {
    FocusScope.of(context).unfocus();
    showComicFilter(
      context,
      sort: sort,
      categories: categories,
      onFilter: onFilter,
    );
  }

  return AppBar(
    elevation: 0,
    scrolledUnderElevation: 0,
    toolbarHeight: 38 + size * 1.4,
    titleSpacing: 0,
    title: CupertinoSearchTextField(
      controller: controller,
      autofocus: autofocus,
      autocorrect: false,
      borderRadius: BorderRadius.circular(22),
      placeholder: '搜索漫画',
      onSubmitted: onSubmitted,
    ),
    actions: [
      Padding(
        padding: const EdgeInsetsDirectional.only(start: 8, end: 12),
        child: Platform.isIOS
            ? IosGlassButton(
                label: label,
                systemImage: filtered
                    ? 'line.3.horizontal.decrease.circle.fill'
                    : 'line.3.horizontal.decrease.circle',
                iconOnly: true,
                selected: filtered,
                onPressed: openFilter,
              )
            : IconButton(
                tooltip: label,
                color: context.colorScheme.primary,
                icon: Icon(
                  filtered
                      ? CupertinoIcons.line_horizontal_3_decrease_circle_fill
                      : CupertinoIcons.line_horizontal_3_decrease_circle,
                ),
                onPressed: openFilter,
              ),
      ),
    ],
  );
}
