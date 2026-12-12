import 'package:material_ui/material_ui.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/common.dart';
import 'package:haka_comic/utils/extension.dart';

import 'package:haka_comic/views/comics/comic_cover.dart';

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

  Widget _buildContent(BuildContext context, ComicBase item) {
    final colors = context.colorScheme;
    final secondary = AppTheme.subhead.copyWith(color: colors.onSurfaceVariant);
    return Semantics(
      button: true,
      selected: isSelecting ? isSelected : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.sectionRadius),
        onTap: isSelecting
            ? () => onItemSelected?.call(null, item)
            : () => context.push('/details/${item.uid}'),
        child: LayoutBuilder(
          builder: (context, box) {
            final cover = (box.maxWidth * 0.31).clamp(68.0, 105.0);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                SizedBox(
                  width: cover,
                  height: cover * 1.42,
                  child: ComicCover(
                    item: item,
                    isSelecting: isSelecting,
                    isSelected: isSelected,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.rowTitle.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          item.author,
                          if (item is Doc) '${item.pagesCount} 页',
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: secondary,
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Text(
                          item.categories.join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: secondary,
                        ),
                      ),
                      Text(
                        [
                          '${formatNumber(item.totalLikes ?? item.likesCount)} 喜欢',
                          if (item.totalViews != null)
                            '${formatNumber(item.totalViews!)} 阅读',
                        ].join('   '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.caption.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Divider(),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
