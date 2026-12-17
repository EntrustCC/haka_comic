import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/utils/common.dart';
import 'package:cc_comic/views/comics/comics_paging.dart';
import 'package:cc_comic/views/comics/common_pagination_footer.dart';
import 'package:cc_comic/views/comics/common_tmi_list.dart';

/// Adapter for remote list pages that provide a page count.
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
    this.onRetry,
    this.summary,
    this.categoryTotal,
    this.emptyTitle = '暂无内容',
    this.emptyDetail,
    this.emptyAction,
  });

  final List<ComicBase> comics;
  final bool loading;
  final int currentPage;
  final int pages;
  final bool pagination;
  final ValueChanged<int> onPageChange;
  final VoidCallback? onLoadMore;
  final ScrollController? scrollController;
  final VoidCallback? onRetry;
  final String? summary;
  final int? categoryTotal;
  final String emptyTitle;
  final String? emptyDetail;
  final Widget? emptyAction;

  @override
  Widget build(BuildContext context) {
    final total = categoryTotal;
    return CommonTMIList(
      comics: comics,
      controller: scrollController,
      heading: total == null ? summary : '共 ${formatNumber(total)} 部漫画',
      paging: pagination && pages > 1
          ? ComicsPagingBar(
              currentPage: currentPage,
              pages: pages,
              enabled: !loading,
              onPageChange: onPageChange,
              inset: true,
            )
          : null,
      emptyTitle: emptyTitle,
      emptyDetail: emptyDetail,
      emptyAction: emptyAction,
      showEmpty: !loading,
      footerBuilder: (_) => CommonPaginationFooter(
        loading: loading,
        onLoadMore: !pagination && currentPage < pages ? onLoadMore : null,
        onRetry: !pagination ? onRetry : null,
        showEnd: !pagination && pages > 1 && currentPage >= pages,
      ),
    );
  }
}
