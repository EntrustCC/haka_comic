import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/common.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/widgets/ui_image.dart';

/// Apple Books 风格漫画行：小封面、清晰标题与次级作者信息。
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
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    return CupertinoButton(
      padding: EdgeInsets.zero,
      pressedOpacity: 0.68,
      onPressed: isSelecting
          ? () => onItemSelected?.call(null, item)
          : () => context.push('/details/${item.uid}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          spacing: 12,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 66,
              height: 94,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: UiImage(
                      url: doc.thumb.url,
                      cacheKey: doc.thumb.cacheKey,
                      cacheWidth: 140,
                      shape: .rectangle,
                      borderRadius: BorderRadius.circular(5),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item is Doc
                        ? '[${item.pagesCount}P]${item.title}'
                        : item.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.rowTitle.copyWith(
                      color: labelColor,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      height: 1.23,
                    ),
                  ),
                  if (item.author.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      item.author,
                      style: AppTheme.subhead.copyWith(color: secondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (item.categories.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      item.categories.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.caption.copyWith(color: secondary),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    _metricText(item),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.caption.copyWith(color: secondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _metricText(ComicBase item) {
    final likes = formatNumber(item.totalLikes ?? item.likesCount);
    final views = item.totalViews == null
        ? null
        : formatNumber(item.totalViews!);
    return views == null ? '$likes 喜欢' : '$likes 喜欢 · $views 浏览';
  }
}
