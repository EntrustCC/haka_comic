import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/views/comics/comics_list_item.dart';
import 'package:haka_comic/views/comics/comics_paging.dart';
import 'package:haka_comic/views/comics/simple_list_item.dart';
import 'package:haka_comic/views/settings/browse_mode.dart';

/// 分类漫画内容由分页栏与列表组成；屏蔽筛选后的空页仍保留翻页入口。
class ComicsPage extends StatelessWidget {
  const ComicsPage({
    super.key,
    required this.comics,
    required this.loading,
    required this.currentPage,
    required this.pages,
    required this.pagination,
    required this.onPageChange,
    this.onLoadMore,
    this.scrollController,
  });

  final List<ComicBase> comics;
  final bool loading;
  final int currentPage;
  final int pages;
  final bool pagination;
  final ValueChanged<int> onPageChange;
  final VoidCallback? onLoadMore;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final simpleMode = AppConf().comicBlockMode == ComicBlockMode.simple;
    return Column(
      children: [
        if (pagination)
          ComicsPagingBar(
            currentPage: currentPage,
            pages: pages,
            enabled: !loading,
            onPageChange: onPageChange,
          ),
        Expanded(
          // 简洁模式保留原有可调整的网格宽度；详细模式采用自适应高度列表行。
          child: simpleMode
              ? _SimpleGrid(
                  comics: comics,
                  loading: loading,
                  scrollController: scrollController,
                  onLoadMore: onLoadMore,
                )
              : _DetailedList(
                  comics: comics,
                  loading: loading,
                  scrollController: scrollController,
                  onLoadMore: onLoadMore,
                ),
        ),
      ],
    );
  }
}

class _SimpleGrid extends StatelessWidget {
  const _SimpleGrid({
    required this.comics,
    required this.loading,
    required this.scrollController,
    required this.onLoadMore,
  });

  final List<ComicBase> comics;
  final bool loading;
  final ScrollController? scrollController;
  final VoidCallback? onLoadMore;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      // 简洁模式同样在下滑接近底部时继续加载。
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 500) onLoadMore?.call();
        return false;
      },
      child: CustomScrollView(
        controller: scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent:
                    (MediaQuery.sizeOf(context).width > 600 ? 135 : 130) *
                    AppConf().scale,
                mainAxisSpacing: 8,
                crossAxisSpacing: 6,
                childAspectRatio: 1 / 1.66,
              ),
              itemCount: comics.length,
              itemBuilder: (context, index) =>
                  SimpleListItem(doc: comics[index]),
            ),
          ),
          SliverToBoxAdapter(child: _LoadingFooter(loading: loading)),
        ],
      ),
    );
  }
}

class _DetailedList extends StatelessWidget {
  const _DetailedList({
    required this.comics,
    required this.loading,
    required this.scrollController,
    required this.onLoadMore,
  });

  final List<ComicBase> comics;
  final bool loading;
  final ScrollController? scrollController;
  final VoidCallback? onLoadMore;

  @override
  Widget build(BuildContext context) {
    final separator = CupertinoColors.separator.resolveFrom(context);
    return NotificationListener<ScrollNotification>(
      // 无限滚动提前加载下一页；请求失败时由页面显示状态并提供重试。
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 500) onLoadMore?.call();
        return false;
      },
      child: CustomScrollView(
        controller: scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          if (comics.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyContent(),
            )
          else
            SliverList.separated(
              itemCount: comics.length,
              itemBuilder: (context, index) =>
                  ComicsListItem(doc: comics[index]),
              separatorBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(left: 92, right: 16),
                child: SizedBox(
                  height: 0.5,
                  child: ColoredBox(color: separator),
                ),
              ),
            ),
          SliverToBoxAdapter(child: _LoadingFooter(loading: loading)),
        ],
      ),
    );
  }
}

class _EmptyContent extends StatelessWidget {
  const _EmptyContent();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '暂无内容',
        style: TextStyle(
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
          fontSize: 17,
        ),
      ),
    );
  }
}

class _LoadingFooter extends StatelessWidget {
  const _LoadingFooter({required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Center(
        child: loading
            ? Semantics(
                liveRegion: true,
                label: '正在加载漫画',
                child: const CupertinoActivityIndicator(radius: 12),
              )
            : null,
      ),
    );
  }
}
