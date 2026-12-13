import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/views/home/navigation.dart';
import 'package:haka_comic/views/categories/category_item.dart';
import 'package:haka_comic/views/categories/category_navigation.dart';
import 'package:haka_comic/widgets/ui_image.dart';

/// 分类页展示视图。
class CategoriesView extends StatelessWidget {
  const CategoriesView({
    super.key,
    required this.shortcuts,
    required this.categories,
    required this.onOpenShortcut,
    required this.onOpenCategory,
    this.scrollController,
    required this.onRefresh,
    required this.onEdit,
    this.loading = false,
    this.loadingFirstPage = false,
    this.error,
    this.onRetry,
    this.bottomClearance = 0,
  });

  final List<CategoryShortcut> shortcuts;
  final List<CategoryDisplayItem> categories;
  final ScrollController? scrollController;
  final Future<void> Function() onRefresh;
  final VoidCallback onEdit;
  final ValueChanged<CategoryShortcut> onOpenShortcut;
  final ValueChanged<CategoryDisplayItem> onOpenCategory;
  final bool loading;
  final bool loadingFirstPage;
  final Object? error;
  final VoidCallback? onRetry;
  final double bottomClearance;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      // 同一父级中的请求状态切换不应把用户带回列表顶部。
      key: const PageStorageKey<String>('categories-scroll-position'),
      controller: scrollController,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        const HomeHeader(title: '分类', showSettings: true),
        CupertinoSliverRefreshControl(onRefresh: onRefresh),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
        if (shortcuts.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _ShortcutGrid(
                key: const ValueKey<String>('shortcut-grid'),
                items: shortcuts,
                onTap: onOpenShortcut,
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Row(
            children: [
              Expanded(child: _CategoryHeader(count: categories.length)),
              CupertinoButton(onPressed: onEdit, child: const Text('编辑')),
            ],
          ),
        ),
        if (error != null && onRetry != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _InlineError(error: error!, onRetry: onRetry),
            ),
          ),
        if (loadingFirstPage)
          const SliverToBoxAdapter(child: _LoadingState())
        else if (categories.isNotEmpty)
          _CategoryRows(items: categories, onTap: onOpenCategory)
        else if (error == null && !loading)
          const SliverToBoxAdapter(child: _EmptyState()),
        if (loading && !loadingFirstPage)
          const SliverToBoxAdapter(child: _LoadingFooter()),
        SliverToBoxAdapter(child: SizedBox(height: bottomClearance)),
      ],
    );
  }
}

/// 两列快捷入口；Dynamic Type 放大时增加行高并切换为两列。
class _ShortcutGrid extends StatelessWidget {
  const _ShortcutGrid({super.key, required this.items, required this.onTap});

  final List<CategoryShortcut> items;
  final ValueChanged<CategoryShortcut> onTap;

  @override
  Widget build(BuildContext context) {
    const baseTextSize = 17.0;
    final scaledTextSize = MediaQuery.textScalerOf(context).scale(baseTextSize);
    final textScale = scaledTextSize / baseTextSize;
    final buttonHeight = math.max(52.0, scaledTextSize + 22);
    final tint = CupertinoDynamicColor.resolve(
      CupertinoTheme.of(context).primaryColor,
      context,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 344 || textScale >= 1.2;
        final columnCount = compact ? 2 : 4;
        final itemWidth =
            (constraints.maxWidth - 8 * (columnCount - 1)) / columnCount;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(label: '快捷入口', count: items.length),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in items)
                  SizedBox(
                    width: itemWidth,
                    child: _ShortcutButton(
                      item: item,
                      height: buttonHeight,
                      compact: compact,
                      tint: tint,
                      onTap: onTap,
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _ShortcutButton extends StatelessWidget {
  const _ShortcutButton({
    required this.item,
    required this.height,
    required this.compact,
    required this.tint,
    required this.onTap,
  });

  final CategoryShortcut item;
  final double height;
  final bool compact;
  final Color tint;
  final ValueChanged<CategoryShortcut> onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: item.title,
      excludeSemantics: true,
      child: CupertinoButton(
        key: ValueKey<String>('shortcut-${item.title}'),
        padding: EdgeInsets.zero,
        minimumSize: Size(44, height),
        pressedOpacity: 0.55,
        borderRadius: BorderRadius.circular(10),
        color: CupertinoDynamicColor.resolve(
          CupertinoColors.tertiarySystemFill,
          context,
        ),
        onPressed: () => onTap(item),
        child: SizedBox(
          height: height,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, size: 20, color: tint),
              const SizedBox(height: 2),
              Text(
                item.title,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
                  fontSize: compact ? null : 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      label: '$label，共 $count 个',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
        child: Text(
          label,
          style: CupertinoTheme.of(context).textTheme.textStyle
              .copyWith(fontSize: 19, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final textTheme = CupertinoTheme.of(context).textTheme;
    return Semantics(
      header: true,
      label: '全部分类，共 $count 个',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 24, 16, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(
                '全部分类',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.textStyle.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 7),
            Text(
              '$count',
              style: textTheme.textStyle.copyWith(
                fontSize: 15,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 两列卡片保留可辨认的缩略图和较长的标题阅读宽度。
class _CategoryRows extends StatelessWidget {
  const _CategoryRows({required this.items, required this.onTap});

  final List<CategoryDisplayItem> items;
  final ValueChanged<CategoryDisplayItem> onTap;

  @override
  Widget build(BuildContext context) {
    final rowCount = (items.length + 1) ~/ 2;
    final scaledTextSize = MediaQuery.textScalerOf(context).scale(16);
    final rowHeight = math.max(84.0, math.max(52.0, scaledTextSize) + 24);
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      sliver: SliverVariedExtentList.builder(
        itemCount: rowCount,
        itemExtentBuilder: (_, _) => rowHeight + 8,
        itemBuilder: (context, rowIndex) {
          final firstIndex = rowIndex * 2;
          final secondIndex = firstIndex + 1;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              height: rowHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _CategoryCard(item: items[firstIndex], onTap: onTap),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: secondIndex < items.length
                        ? _CategoryCard(item: items[secondIndex], onTap: onTap)
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.item, required this.onTap});

  final CategoryDisplayItem item;
  final ValueChanged<CategoryDisplayItem> onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = CupertinoTheme.of(context).textTheme;
    final tile = Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
      child: Row(
        children: [
          _CategoryThumbnail(item: item),
          const SizedBox(width: 8),
          Expanded(
            child: _CategoryTitle(
              title: item.title,
              textStyle: textTheme.textStyle,
              color: item.enabled
                  ? null
                  : CupertinoColors.tertiaryLabel.resolveFrom(context),
            ),
          ),
          ExcludeSemantics(
            child: Icon(
              item.enabled
                  ? CupertinoIcons.chevron_forward
                  : CupertinoIcons.lock,
              size: item.enabled ? 15 : 13,
              color: item.enabled
                  ? CupertinoColors.tertiaryLabel.resolveFrom(context)
                  : CupertinoColors.tertiaryLabel.resolveFrom(context),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: item.enabled,
      label: item.title,
      hint: item.enabled ? null : '网页分类，当前不可打开',
      excludeSemantics: true,
      child: CupertinoButton(
        key: ValueKey<String>('category-${item.key}'),
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        pressedOpacity: 0.58,
        borderRadius: BorderRadius.circular(12),
        color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
          context,
        ),
        onPressed: item.enabled ? () => onTap(item) : null,
        child: tile,
      ),
    );
  }
}

class _CategoryThumbnail extends StatelessWidget {
  const _CategoryThumbnail({required this.item});

  final CategoryDisplayItem item;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 52,
      child: ExcludeSemantics(
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
            borderRadius: BorderRadius.circular(7),
          ),
          child: AspectRatio(
            aspectRatio: 1,
            child: UiImage(
              url: item.imageUrl,
              cacheKey: item.cacheKey,
              cacheWidth: 104,
              filterQuality: FilterQuality.medium,
              shape: BoxShape.rectangle,
              borderRadius: BorderRadius.circular(7),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryTitle extends StatelessWidget {
  const _CategoryTitle({
    required this.title,
    required this.textStyle,
    this.color,
  });

  final String title;
  final TextStyle textStyle;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: textStyle.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: color,
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: onRetry != null,
        liveRegion: true,
        label: '分类加载失败。${error.toString()}',
        hint: onRetry == null ? null : '重新加载分类',
        excludeSemantics: true,
        child: CupertinoButton(
          minimumSize: const Size(44, 44),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
            context,
          ),
          onPressed: onRetry,
          child: const Row(
            children: [
              Icon(CupertinoIcons.refresh, size: 18),
              SizedBox(width: 8),
              Expanded(child: Text('加载失败，点按重试')),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingFooter extends StatelessWidget {
  const _LoadingFooter();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: '正在刷新分类',
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CupertinoActivityIndicator()),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    // 首次加载保持紧凑。
    return Semantics(
      liveRegion: true,
      label: '正在加载分类',
      child: const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CupertinoActivityIndicator(),
              SizedBox(width: 8),
              Text('正在加载分类…'),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: '暂无分类',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            '暂无分类',
            key: const ValueKey<String>('categories-empty'),
            style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
        ),
      ),
    );
  }
}
