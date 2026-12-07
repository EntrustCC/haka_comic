import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/widgets/base_page.dart';
import 'package:haka_comic/widgets/empty.dart';
import 'package:haka_comic/widgets/ui_image.dart';

const double _kPreviewHeight = 135;
const double _kComicItemWidth = 100;

class ComicSection extends StatelessWidget {
  const ComicSection({
    super.key,
    required this.title,
    required this.icon,
    required this.route,
    required this.isEmpty,
    required this.itemCount,
    required this.itemBuilder,
    required this.onRetry,
    this.isLoading = false,
    this.error,
    this.count,
  });

  final String title;
  final IconData icon;
  final String route;
  final bool isEmpty;
  final bool isLoading;
  final Object? error;
  final VoidCallback onRetry;
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.brightnessOf(context) == Brightness.dark;
    final labelColor = isDark ? AppTheme.darkLabel : AppTheme.label;
    final secondary =
        isDark ? AppTheme.darkSecondaryLabel : AppTheme.secondaryLabel;

    return InkWell(
      onTap: () => context.push(route),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.sectionInset,
              16,
              AppTheme.sectionInset,
              8,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 17,
                  color: context.colorScheme.primary,
                ),
                const SizedBox(width: 7),
                Text(
                  title,
                  style: AppTheme.title.copyWith(color: labelColor),
                ),
                if (count != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    '$count',
                    style: AppTheme.caption.copyWith(color: secondary),
                  ),
                ],
                const Spacer(),
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: isDark ? AppTheme.darkTertiaryLabel : AppTheme.tertiaryLabel,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.sectionInset,
              0,
              AppTheme.sectionInset,
              8,
            ),
            child: SizedBox(
              height: _kPreviewHeight,
              child: BasePage(
                isLoading: isLoading,
                onRetry: onRetry,
                error: error,
                errorBuilder: (_) => Center(
                  child: IconButton(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                  ),
                ),
                child: isEmpty
                    ? const Empty(
                        imageWidth: _kComicItemWidth,
                        height: double.infinity,
                      )
                    : _buildList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemBuilder: itemBuilder,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemCount: itemCount,
    );
  }
}

class ComicItem extends StatelessWidget {
  const ComicItem({
    super.key,
    required this.url,
    required this.uid,
    this.cacheKey,
  });

  final String url;
  final String uid;
  final String? cacheKey;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/details/$uid'),
      borderRadius: BorderRadius.circular(AppTheme.coverRadius),
      child: SizedBox(
        width: _kComicItemWidth,
        child: UiImage(
          url: url,
          cacheKey: cacheKey,
          cacheWidth: 150,
          shape: .rectangle,
          borderRadius: BorderRadius.circular(AppTheme.coverRadius),
        ),
      ),
    );
  }
}
