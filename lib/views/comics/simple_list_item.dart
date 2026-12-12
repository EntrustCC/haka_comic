import 'package:material_ui/material_ui.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/views/comics/comic_cover.dart';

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

    return child;
  }

  Widget _buildContent(BuildContext context, ComicBase item) {
    final colors = context.colorScheme;
    return Semantics(
      button: true,
      selected: isSelecting ? isSelected : null,
      child: InkWell(
        onTap: isSelecting
            ? () => onItemSelected?.call(null, item)
            : () => context.push('/details/${item.uid}'),
        borderRadius: BorderRadius.circular(AppTheme.coverRadius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1 / 1.4,
              child: ComicCover(
                item: item,
                isSelecting: isSelecting,
                isSelected: isSelected,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.subhead.copyWith(
                fontWeight: FontWeight.w500,
                color: colors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
