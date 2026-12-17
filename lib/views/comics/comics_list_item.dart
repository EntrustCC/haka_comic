import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:go_router/go_router.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/utils/common.dart';
import 'package:cc_comic/widgets/ui_image.dart';

/// 分类列表沿用 Apple Books 的紧凑行距；内容变化由自适应高度承载。
class ComicsListItem extends StatelessWidget {
  const ComicsListItem({
    super.key,
    required this.doc,
    this.contextMenu,
    this.onItemSelected,
    this.enableDefaultGestures = true,
    this.isSelected = false,
    this.isSelecting = false,
  });

  static const _coverWidth = 64.0;
  static const _horizontalPadding = 12.0;
  static const _coverGap = 12.0;
  static const textInset = _horizontalPadding + _coverWidth + _coverGap;

  final ComicBase doc;
  final ContextMenu? contextMenu;
  final void Function(dynamic, ComicBase)? onItemSelected;
  final bool enableDefaultGestures;
  final bool isSelected;
  final bool isSelecting;

  @override
  Widget build(BuildContext context) {
    Widget child = Semantics(
      selected: isSelecting ? isSelected : null,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        pressedOpacity: 0.68,
        onPressed: isSelecting
            ? () => onItemSelected?.call(null, doc)
            : () => context.push('/details/${doc.uid}'),
        child: _ShelfRow(
          doc: doc,
          isSelected: isSelected,
          isSelecting: isSelecting,
        ),
      ),
    );

    if (contextMenu != null) {
      child = ContextMenuRegion(
        contextMenu: contextMenu!,
        enableDefaultGestures: enableDefaultGestures,
        onItemSelected: (value) => onItemSelected?.call(value, doc),
        child: child,
      );
    }
    return child;
  }
}

class _ShelfRow extends StatelessWidget {
  const _ShelfRow({
    required this.doc,
    required this.isSelected,
    required this.isSelecting,
  });

  final ComicBase doc;
  final bool isSelected;
  final bool isSelecting;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(16) >= 23;
    final label = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final metadata = [
      if (doc.finished) '完结',
      if (doc case Doc(:final pagesCount) when pagesCount > 0) '$pagesCount 页',
      '${formatNumber(doc.totalLikes ?? doc.likesCount)} 喜欢',
    ].join(' · ');
    final spokenDetails = [
      metadata,
      if (doc.totalViews case final views?) '${formatNumber(views)} 浏览',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ComicsListItem._horizontalPadding,
        vertical: 10,
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: SizedBox(
              width: ComicsListItem._coverWidth,
              height: 90,
              child: UiImage(
                url: doc.thumb.url,
                cacheKey: doc.thumb.cacheKey,
                cacheWidth: 128,
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
          const SizedBox(width: ComicsListItem._coverGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.title,
                  maxLines: largeText ? 3 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: label,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                    letterSpacing: -0.25,
                  ),
                ),
                if (doc.author.trim().isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    doc.author.trim(),
                    maxLines: largeText ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: secondary,
                      fontSize: 14,
                      height: 1.25,
                    ),
                  ),
                ],
                const SizedBox(height: 5),
                Semantics(
                  label: spokenDetails,
                  excludeSemantics: true,
                  child: Text(
                    metadata,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: secondary,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ExcludeSemantics(
            child: Icon(
              isSelecting
                  ? (isSelected
                        ? CupertinoIcons.check_mark_circled_solid
                        : CupertinoIcons.circle)
                  : CupertinoIcons.chevron_forward,
              size: isSelecting ? 22 : 14,
              color: isSelecting && isSelected
                  ? CupertinoTheme.of(context).primaryColor
                  : secondary,
            ),
          ),
        ],
      ),
    );
  }
}
