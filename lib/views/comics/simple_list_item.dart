import 'package:material_ui/material_ui.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/widgets/ui_image.dart';

class SimpleListItem extends StatelessWidget {
  const SimpleListItem({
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

    return Stack(
      children: [
        Positioned.fill(child: child),

        if (item.finished)
          Positioned(
            left: 4,
            bottom: 30,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xB3000000),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '完结',
                style: AppTheme.caption.copyWith(
                  color: CupertinoColors.white,
                  fontSize: 11,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildContent(BuildContext context, ComicBase item) {
    final isDark = Theme.brightnessOf(context) == Brightness.dark;
    return GestureDetector(
      onTap: isSelecting
          ? () => onItemSelected?.call(null, item)
          : () => context.push('/details/${item.uid}'),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: isSelected
            ? BoxDecoration(
                color: isDark ? AppTheme.darkFill : AppTheme.fill,
                borderRadius: BorderRadius.circular(AppTheme.coverRadius + 2),
              )
            : null,
        child: SingleChildScrollView(
          child: Column(
            spacing: 5,
            children: [
              AspectRatio(
                aspectRatio: 1 / 1.4,
                child: UiImage(
                  url: doc.thumb.url,
                  cacheKey: doc.thumb.cacheKey,
                  cacheWidth: 140,
                  shape: .rectangle,
                  borderRadius: BorderRadius.circular(AppTheme.coverRadius),
                ),
              ),
              Text(
                item.title,
                style: AppTheme.caption.copyWith(
                  color: isDark ? AppTheme.darkLabel : AppTheme.label,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
