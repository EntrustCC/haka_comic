import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/mixin/pagination.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/providers/block_provider.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/views/comics/comics_page.dart';
import 'package:haka_comic/widgets/error_page.dart';
import 'package:haka_comic/widgets/empty.dart';
import 'package:haka_comic/widgets/ios/ios_menu_button.dart';
import 'package:haka_comic/widgets/ios/ios_page_scaffold.dart';

class Comics extends StatefulWidget {
  const Comics({
    super.key,
    this.t,
    this.c,
    this.a,
    this.ct,
    this.ca,
    this.navigationTitle,
  });

  // Tag
  final String? t;

  // 分类
  final String? c;

  // 作者
  final String? a;

  // 汉化组
  final String? ct;

  // 上传者
  final String? ca;

  final String? navigationTitle;

  @override
  State<Comics> createState() => _ComicsState();
}

class _ComicsState extends State<Comics> with RequestMixin, PaginationMixin {
  ComicSortType sortType = ComicSortType.dd;
  int page = 1;
  bool _pageRequestLoading = false;
  bool _loadMoreScheduled = false;

  late final handler = fetchComics.useRequest(
    defaultParams: ComicsPayload(
      c: widget.c,
      s: sortType,
      page: page,
      t: widget.t,
      ca: widget.ca,
      a: widget.a,
      ct: widget.ct,
    ),
    onSuccess: (data, _) {
      Log.i("Fetch comics success", data.toString());
    },
    onError: (e, _) {
      Log.e('Fetch comics failed', error: e);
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
  List<RequestHandler> registerHandler() => [handler];

  @override
  Future<void> loadMore() async {
    final pages = handler.state.data?.comics.pages ?? 1;
    if (page >= pages) return;
    await _onPageChange(page + 1);
  }

  void _scheduleLoadMore() {
    if (_loadMoreScheduled || _pageRequestLoading || pagination) return;
    _loadMoreScheduled = true;
    // 避免滚动通知在 build 阶段触发修改页面状态。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMoreScheduled = false;
      if (mounted) unawaited(loadMore());
    });
  }

  Future<void> _onPageChange(int page) async {
    final lastPage = handler.state.data?.comics.pages ?? 1;
    if (page < 1 || page > lastPage || _pageRequestLoading) return;
    setState(() {
      this.page = page;
      _pageRequestLoading = true;
    });
    try {
      await handler.run(
        ComicsPayload(
          c: widget.c,
          s: sortType,
          page: page,
          t: widget.t,
          ca: widget.ca,
          a: widget.a,
          ct: widget.ct,
        ),
      );
    } finally {
      if (mounted) setState(() => _pageRequestLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title =
        widget.c ?? widget.t ?? widget.a ?? widget.ct ?? widget.ca ?? '最近更新';
    return IosPageScaffold(
      title: widget.navigationTitle ?? title,
      trailing: IosMenuButton(
        tooltip: '排序',
        // 原生按钮以符号显示当前选中的排序方式。
        systemImage: 'arrow.up.arrow.down',
        semanticValue: sortType.title,
        icon: CupertinoIcons.arrow_up_arrow_down,
        items: ComicSortType.values
            .map(
              (type) => IosMenuItem(
                id: type.name,
                title: type.title,
                selected: type == sortType,
                enabled: !_pageRequestLoading,
              ),
            )
            .toList(),
        onSelected: (id) => _onSortTypeChange(
          ComicSortType.values.firstWhere((type) => type.name == id),
        ),
      ),
      body: switch (handler.state) {
        RequestState(:final data) when data != null => _buildComicList(data),
        Error(:final error) => ErrorPage(
          errorMessage: error.toString(),
          onRetry: handler.refresh,
        ),
        _ => const Center(child: CupertinoActivityIndicator()),
      },
    );
  }

  Widget _buildComicList(ComicsResponse data) {
    final comics = context.filtered(data.comics.docs);
    if (data.comics.docs.isEmpty && data.comics.pages <= 1) {
      return const Empty();
    }

    return ComicsPage(
      comics: comics,
      loading: handler.state.loading,
      currentPage: page,
      pages: data.comics.pages,
      pagination: pagination,
      onPageChange: (target) => unawaited(_onPageChange(target)),
      onLoadMore: _scheduleLoadMore,
      scrollController: pagination ? null : scrollController,
    );
  }

  void _onSortTypeChange(ComicSortType type) {
    if (type == sortType) return;
    setState(() {
      sortType = type;
      page = 1;
      _pageRequestLoading = false;
    });
    handler.mutate(ComicsResponse.empty);
    unawaited(handler.run(
      ComicsPayload(
        c: widget.c,
        s: type,
        page: 1,
        t: widget.t,
        ca: widget.ca,
        a: widget.a,
        ct: widget.ct,
      ),
    ));
  }
}
