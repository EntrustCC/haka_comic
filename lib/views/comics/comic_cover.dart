import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoColors;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/widgets/ui_image.dart';

class ComicCover extends StatelessWidget {
  const ComicCover({
    super.key,
    required this.item,
    required this.isSelecting,
    required this.isSelected,
  });
  final ComicBase item;
  final bool isSelecting;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        UiImage(
          url: item.thumb.url,
          cacheKey: item.thumb.cacheKey,
          cacheWidth: 150,
          borderRadius: BorderRadius.circular(AppTheme.coverRadius),
        ),
        if (item.finished)
          Positioned(
            left: 4,
            bottom: 4,
            right: 4,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xBF000000),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  child: Text(
                    '完结',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.caption.copyWith(
                      color: CupertinoColors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (isSelecting)
          Positioned(
            top: 4,
            right: 4,
            child: CircleAvatar(
              radius: 12,
              backgroundColor: isSelected ? colors.primary : colors.surface,
              child: Icon(
                isSelected ? Icons.check : Icons.circle_outlined,
                size: 18,
                color: isSelected ? colors.onPrimary : colors.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
