import 'package:cupertino_ui/cupertino_ui.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart' show Tooltip;
import 'package:cc_comic/mixin/batch_select.dart';
import 'package:cc_comic/mixin/pagination.dart';
import 'package:cc_comic/network/http.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/router/aware_page_wrapper.dart';
import 'package:cc_comic/utils/common.dart';
import 'package:cc_comic/utils/log.dart';
import 'package:cc_comic/utils/request/request.dart';
import 'package:cc_comic/views/comics/common_pagination_footer.dart';
import 'package:cc_comic/views/comics/common_tmi_list.dart';
import 'package:cc_comic/views/comics/comics_paging.dart';
import 'package:cc_comic/widgets/ios/ios_menu_button.dart';
import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:cc_comic/widgets/error_page.dart';

class Favorites extends StatefulWidget {
  const Favorites({super.key, this.fetch = fetchFavoriteComics});

  final Future<ComicsResponse> Function(UserFavoritePayload) fetch;

  @override
  State<Favorites> createState() => _FavoritesState();
}

class _FavoritesState extends State<Favorites>
    with RequestMixin, PaginationMixin, BatchSelectMixin {
  int _page = 1;
  int? _failedAppend;
  ComicSortType _sortType = ComicSortType.dd;

  late final _handler = widget.fetch.useRequest(
    defaultParams: UserFavoritePayload(page: _page, sort: _sortType),
    onSuccess: (data, _) {
      Log.i('Fetch favorite comics success', data.toString());
    },
    onError: (e, _) {
      Log.e('Fetch favorite comics error', error: e);
    },
    reducer: pagination
        ? null
        : (prev, current) {
            if (prev == null) return current;
            return current.copyWith.comics(
              docs: [...prev.comics.docs, ...current.comics.docs],
            );
          },
  );

  @override
  List<RequestHandler> registerHandler() => [_handler];

  @override
  Future<void> loadMore() async {
    final pages = _handler.state.data?.comics.pages ?? 1;
    if (_page >= pages || _failedAppend != null || isSelecting) return;
    await _onPageChange(_page + 1);
  }

  Future<void> _onPageChange(int page) async {
    if (_handler.state.loading || isDownloading) return;
    final previous = _handler.state.data;
    setState(() {
      _failedAppend = null;
      isSelecting = false;
      selectedCids = {};
    });
    await _handler.run(UserFavoritePayload(page: page, sort: _sortType));
    if (!mounted) return;
    if (_handler.state.hasError && !pagination && previous != null) {
      _failedAppend = page;
      _handler.mutate(previous);
      return;
    }
    setState(() => _page = page);
  }

  void _onSortChange(ComicSortType sortType) {
    if (sortType == _sortType || _handler.state.loading || isDownloading) {
      return;
    }
    setState(() {
      _page = 1;
      _sortType = sortType;
      _failedAppend = null;
      isSelecting = false;
      selectedCids = {};
    });
    _handler.mutate(ComicsResponse.empty);
    _handler.run(UserFavoritePayload(page: 1, sort: sortType));
  }

  @override
  Widget build(BuildContext context) {
    return RouteAwarePageWrapper(
      builder: (context, completed) {
        final data = _handler.state.data;
        final comics = data?.comics.docs ?? [];
        final retryPage = _failedAppend;
        final loading = _handler.state.loading;
        return IosPageScaffold(
          title: isSelecting ? '已选 ${selectedCids.length} 项' : '收藏漫画',
          automaticallyImplyLeading: !isSelecting,
          leading: isSelecting
              ? _SelectionButton(
                  icon: CupertinoIcons.xmark,
                  label: '退出选择',
                  onPressed: exitSelectionMode,
                )
              : null,
          trailing: isSelecting
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SelectionButton(
                      icon: CupertinoIcons.checkmark_alt_circle,
                      label: '全选',
                      onPressed: () => selectAll(comics),
                    ),
                    _SelectionButton(
                      icon: CupertinoIcons.arrow_right_arrow_left,
                      label: '反选',
                      onPressed: () => invertSelection(comics),
                    ),
                  ],
                )
              : IosMenuButton(
                  tooltip: '排序',
                  systemImage: 'arrow.up.arrow.down',
                  icon: CupertinoIcons.arrow_up_arrow_down,
                  semanticValue: _sortType.title,
                  items: [
                    for (final type in [ComicSortType.dd, ComicSortType.da])
                      IosMenuItem(
                        id: type.name,
                        title: type.title,
                        selected: type == _sortType,
                        enabled: !loading && !isDownloading,
                      ),
                  ],
                  onSelected: (id) =>
                      _onSortChange(ComicSortType.values.byName(id)),
                ),
          body: Column(
            children: [
              Expanded(
                child: switch (_handler.state) {
                  RequestState(:final data) when data != null => CommonTMIList(
                    comics: data.comics.docs,
                    heading: '共 ${formatNumber(data.comics.total)} 部漫画',
                    summary: isSelecting ? '点按书目选择' : '排序：${_sortType.title}',
                    emptyTitle: '还没有收藏漫画',
                    emptyDetail: '在漫画详情收藏后，会在这里看到它。',
                    showEmpty: !loading,
                    selectedCids: isSelecting ? selectedCids : null,
                    onItemLongPress: (comic) {
                      if (!isSelecting) enterSelectionMode(comic.uid);
                    },
                    onItemSelected: isSelecting
                        ? (_, comic) => toggleItem(comic.uid)
                        : null,
                    enableDefaultGestures: !isSelecting,
                    paging: pagination && data.comics.pages > 1
                        ? ComicsPagingBar(
                            currentPage: _page,
                            pages: data.comics.pages,
                            enabled: !isDownloading && !loading,
                            onPageChange: (page) =>
                                unawaited(_onPageChange(page)),
                            inset: true,
                          )
                        : null,
                    controller: pagination ? null : scrollController,
                    footerBuilder: (_) => CommonPaginationFooter(
                      loading: loading,
                      onLoadMore:
                          !pagination &&
                              !isSelecting &&
                              _page < data.comics.pages
                          ? loadMore
                          : null,
                      onRetry: retryPage == null || isSelecting
                          ? null
                          : () => _onPageChange(retryPage),
                      showEnd:
                          !pagination &&
                          data.comics.pages > 1 &&
                          _page >= data.comics.pages,
                    ),
                  ),
                  Error() => ErrorPage(
                    errorMessage: '收藏加载失败，请重试',
                    onRetry: _handler.refresh,
                  ),
                  _ => const Center(child: CupertinoActivityIndicator()),
                },
              ),
              if (isSelecting && selectedCids.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: CupertinoButton.filled(
                      onPressed: isDownloading
                          ? null
                          : () => batchDownload(comics),
                      child: isDownloading
                          ? const CupertinoActivityIndicator()
                          : Text('批量下载(${selectedCids.length})'),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SelectionButton extends StatelessWidget {
  const _SelectionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        onPressed: onPressed,
        child: Icon(icon, size: 20),
      ),
    );
  }
}
