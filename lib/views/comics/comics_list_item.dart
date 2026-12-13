import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/utils/common.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/widgets/ui_image.dart';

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

  final ComicBase doc;
  final ContextMenu? contextMenu;
  final void Function(dynamic, ComicBase)? onItemSelected;
  final bool enableDefaultGestures;
  final bool isSelected;
  final bool isSelecting;

  @override
  Widget build(BuildContext context) {
    Widget child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: isSelecting
          ? () => onItemSelected?.call(null, doc)
          : () => context.push('/details/${doc.uid}'),
      child: _ComicRow(doc: doc, isSelected: isSelected),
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

class _ComicRow extends StatelessWidget {
  const _ComicRow({required this.doc, required this.isSelected});

  final ComicBase doc;
  final bool isSelected;

  static const double _coverWidth = 64;

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final tertiary = CupertinoColors.tertiaryLabel.resolveFrom(context);
    final category = doc.categories.isEmpty ? null : doc.categories.join(' · ');
    final likes = formatNumber(doc.totalLikes ?? doc.likesCount);
    final views = doc.totalViews == null
        ? null
        : formatNumber(doc.totalViews!);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Cover(doc: doc, selected: isSelected, width: _coverWidth),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _displayTitle(doc),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: CupertinoColors.label.resolveFrom(context),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.32,
                    height: 1.25,
                  ),
                ),
                if (doc.author.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    doc.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: secondary,
                      fontSize: 14,
                      height: 1.3,
                    ),
                  ),
                ],
                if (category != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: secondary,
                      fontSize: 13,
                      height: 1.3,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  views == null ? '$likes 喜欢' : '$likes 喜欢 · $views 浏览',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: tertiary,
                    fontSize: 12,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _displayTitle(ComicBase item) => item is Doc
      ? '[${item.pagesCount}P]${item.title}'
      : item.title;
}

class _Cover extends StatelessWidget {
  const _Cover({
    required this.doc,
    required this.selected,
    required this.width,
  });

  final ComicBase doc;
  final bool selected;
  final double width;

  @override
  Widget build(BuildContext context) {
    // 根据字体放大程度增加封面高度，避免长标题被封面高度限制。
    final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final height = math.max(
      width * 1.42,
      92.0 * math.min(textScale, 1.35),
    );
    return Semantics(
      image: true,
      label: '${doc.title}封面',
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            UiImage(
              url: doc.thumb.url,
              cacheKey: doc.thumb.cacheKey,
              cacheWidth: 128,
              shape: .rectangle,
              borderRadius: BorderRadius.circular(6),
              border: selected
                  ? Border.all(
                      color: CupertinoTheme.of(context).primaryColor,
                      width: 2,
                    )
                  : null,
            ),
            if (doc.finished)
              Positioned(
                left: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xB3000000),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(6),
                      bottomLeft: Radius.circular(6),
                      topRight: Radius.circular(4),
                    ),
                  ),
                  child: const Text(
                    '完结',
                    style: TextStyle(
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
    );
  }
}
