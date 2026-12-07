import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoColors;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/common.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/widgets/tag.dart';
import 'package:haka_comic/widgets/ui_image.dart';

/// 漫画列表卡片。iOS 风格：
/// - 封面 6pt 圆角，90:130 固定比例
/// - 标题 16pt medium，最多两行
/// - 作者名用主色（iOS 里"可点文字"的惯例）
/// - 统计数字统一为次级灰，不再用红/黄/绿三色抢注意力
/// - 完结标记改为封面左下角的半透明黑底小字，不再用切角绿块
class ListItem extends StatelessWidget {
  const ListItem({
    super.key,
    required this.doc,
    this.contextMenu,
    this.onItemSelected,
    this.enableDefaultGestures = true,
    this.isSelected = false,
    this.isSelecting = false,
  });

  final ComicBase doc;
  final ContextMenu? contextMenu;
  final void Function(dynamic, ComicBase)? onItemSelected;
  final bool enableDefaultGestures;
  final bool isSelected;
  final bool isSelecting;

  @override
  Widget build(BuildContext context) {
    final item = doc;

    Widget child = _buildContent(context, item);

    if (contextMenu != null) {
      child = ContextMenuRegion(
        contextMenu: contextMenu!,
        enableDefaultGestures: enableDefaultGestures,
        onItemSelected: (value) => onItemSelected?.call(value, item),
        child: child,
      );
    }

    return child;
  }

  Widget _buildCategories(List<String> categories) {
    return SingleChildScrollView(
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: categories.map((e) => Tag(tag: e)).toList(),
      ),
    );
  }

  Widget _buildContent(BuildContext context, ComicBase item) {
    final isDark = context.brightness == Brightness.dark;
    final labelColor = isDark ? AppTheme.darkLabel : AppTheme.label;
    final secondary =
        isDark ? AppTheme.darkSecondaryLabel : AppTheme.secondaryLabel;
    final tertiary =
        isDark ? AppTheme.darkTertiaryLabel : AppTheme.tertiaryLabel;

    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.coverRadius),
      onTap: isSelecting
          ? () => onItemSelected?.call(null, item)
          : () => context.push('/details/${item.uid}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          spacing: 10,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 90 / 130,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: UiImage(
                      url: doc.thumb.url,
                      cacheKey: doc.thumb.cacheKey,
                      cacheWidth: 180,
                      shape: .rectangle,
                      borderRadius: BorderRadius.circular(AppTheme.coverRadius),
                      border: isSelected
                          ? Border.all(
                              color: context.colorScheme.primary,
                              width: 2,
                            )
                          : null,
                    ),
                  ),
                  if (item.finished)
                    Positioned(
                      left: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: const BoxDecoration(
                          color: Color(0xB3000000),
                          borderRadius: BorderRadius.only(
                            topRight: Radius.circular(AppTheme.coverRadius),
                            bottomLeft: Radius.circular(AppTheme.coverRadius),
                          ),
                        ),
                        child: Text(
                          '完结',
                          style: AppTheme.caption.copyWith(
                            color: CupertinoColors.white,
                            fontSize: 10,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                spacing: 4,
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item is Doc
                        ? '[${item.pagesCount}P]${item.title}'
                        : item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.rowTitle.copyWith(
                      color: labelColor,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                    ),
                  ),
                  Text(
                    item.author,
                    style: AppTheme.caption.copyWith(
                      color: context.colorScheme.primary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Expanded(child: _buildCategories(item.categories)),
                  Row(
                    children: [
                      Icon(Icons.favorite_border, size: 12, color: tertiary),
                      const SizedBox(width: 3),
                      Text(
                        formatNumber(item.totalLikes ?? item.likesCount),
                        style: AppTheme.caption.copyWith(color: secondary),
                      ),
                      if (item.totalViews != null) ...[
                        const SizedBox(width: 12),
                        Icon(
                          Icons.visibility_outlined,
                          size: 12,
                          color: tertiary,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          formatNumber(item.totalViews!),
                          style: AppTheme.caption.copyWith(color: secondary),
                        ),
                      ],
                    ],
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
