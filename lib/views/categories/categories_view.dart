import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cc_comic/views/home/navigation.dart';
import 'package:cc_comic/views/categories/category_item.dart';
import 'package:cc_comic/views/categories/category_navigation.dart';
import 'package:cc_comic/widgets/ui_image.dart';

/// 分类页展示视图。
class CategoriesView extends StatelessWidget {
  const CategoriesView({
    super.key,
    required this.shortcuts,
    required this.categories,
    required this.onOpenShortcut,
    required this.onOpenCategory,
    this.scrollController,
    this.leadingContent,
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
  final Widget? leadingContent;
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
        if (leadingContent case final Widget content)
          SliverToBoxAdapter(child: content),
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
              child: _InlineError(onRetry: onRetry),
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

/// 隐藏部分入口时铺满剩余空间；大字和窄屏减少列数，不裁切标签。
class _ShortcutGrid extends StatelessWidget {
  const _ShortcutGrid({super.key, required this.items, required this.onTap});

  final List<CategoryShortcut> items;
  final ValueChanged<CategoryShortcut> onTap;

  @override
  Widget build(BuildContext context) {
    final labelSize = MediaQuery.textScalerOf(context).scale(14);
    final tint = CupertinoDynamicColor.resolve(
      CupertinoTheme.of(context).primaryColor,
      context,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final slots = ((constraints.maxWidth + 8) / (labelSize * 4 + 22))
            .floor()
            .clamp(1, items.length);
        final columnCount = items.length == 4 && slots == 3 ? 2 : slots;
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
    required this.tint,
    required this.onTap,
  });

  final CategoryShortcut item;
  final Color tint;
  final ValueChanged<CategoryShortcut> onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: item.title,
      onTap: () => onTap(item),
      excludeSemantics: true,
      child: CupertinoButton(
        key: ValueKey<String>('shortcut-${item.title}'),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        minimumSize: const Size(44, 64),
        pressedOpacity: 0.55,
        borderRadius: BorderRadius.circular(16),
        color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
          context,
        ),
        onPressed: () => onTap(item),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(item.icon, size: 23, color: tint),
            const SizedBox(height: 6),
            Text(
              item.title,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
                fontSize: 14,
                color: CupertinoColors.label.resolveFrom(context),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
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

/// 以可用宽度与文字大小决定列数，避免大字时每行只剩一个汉字。
class _CategoryRows extends StatelessWidget {
  const _CategoryRows({required this.items, required this.onTap});

  final List<CategoryDisplayItem> items;
  final ValueChanged<CategoryDisplayItem> onTap;

  @override
  Widget build(BuildContext context) {
    final font = MediaQuery.textScalerOf(context).scale(16);
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final columns =
              ((constraints.crossAxisExtent + 10) / (104 + font * 4))
                  .floor()
                  .clamp(1, 6);
          return SliverGrid.builder(
            itemCount: items.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: math.max(76.0, 20 + font * 3.0),
            ),
            itemBuilder: (_, index) =>
                _CategoryCard(item: items[index], onTap: onTap),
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
      padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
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
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      enabled: item.enabled,
      onTap: item.enabled ? () => onTap(item) : null,
      label: item.title,
      hint: item.enabled ? null : '网页分类，当前不可打开',
      excludeSemantics: true,
      child: CupertinoButton(
        key: ValueKey<String>('category-${item.key}'),
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        pressedOpacity: 0.58,
        borderRadius: BorderRadius.circular(16),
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
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: textStyle.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: color,
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({this.onRetry});
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: onRetry != null,
        liveRegion: true,
        label: '分类加载失败',
        onTap: onRetry,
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
