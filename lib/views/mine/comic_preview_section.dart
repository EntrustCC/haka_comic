import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoIcons, CupertinoActivityIndicator;

import 'package:haka_comic/widgets/ui_image.dart';

const double _kPreviewHeight = 135;
const double _kComicItemWidth = 100;

class ComicSection extends StatelessWidget {
  const ComicSection({
    super.key,
    required this.title,
    required this.emptyText,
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
  final String emptyText;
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
    final colors = context.colorScheme;
    final font = MediaQuery.textScalerOf(context).scale(14);
    final width = (_kComicItemWidth + (font - 14) * 3).clamp(100.0, 170.0);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            header: true,
            child: InkWell(
              onTap: () => context.push(route),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: AppTheme.title.copyWith(
                          fontSize: 21,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                    if (count != null)
                      Text(
                        '$count',
                        style: AppTheme.subhead.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    const SizedBox(width: 6),
                    Icon(
                      CupertinoIcons.chevron_right,
                      size: 16,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CupertinoActivityIndicator(),
              ),
            )
          else if (error != null)
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(CupertinoIcons.refresh),
              label: Text('重新加载$title'),
            )
          else if (isEmpty)
            Text(
              emptyText,
              style: AppTheme.subhead.copyWith(color: colors.onSurfaceVariant),
            )
          else
            SizedBox(
              height:
                  width * (_kPreviewHeight / _kComicItemWidth) + 8 + font * 2.8,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemBuilder: (context, index) =>
                    SizedBox(width: width, child: itemBuilder(context, index)),
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemCount: itemCount,
              ),
            ),
        ],
      ),
    );
  }
}

class ComicItem extends StatelessWidget {
  const ComicItem({
    super.key,
    required this.url,
    required this.title,
    required this.uid,
    this.cacheKey,
  });
  final String url;
  final String title;
  final String uid;
  final String? cacheKey;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => context.push('/details/$uid'),
        borderRadius: BorderRadius.circular(AppTheme.coverRadius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: _kComicItemWidth / _kPreviewHeight,
              child: UiImage(
                url: url,
                cacheKey: cacheKey,
                cacheWidth: 150,
                borderRadius: BorderRadius.circular(AppTheme.coverRadius),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.subhead.copyWith(
                color: context.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
