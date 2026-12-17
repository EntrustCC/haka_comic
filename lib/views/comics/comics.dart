import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cc_comic/mixin/pagination.dart';
import 'package:cc_comic/network/http.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/providers/block_provider.dart';
import 'package:cc_comic/utils/log.dart';
import 'package:cc_comic/utils/request/request.dart';
import 'package:cc_comic/views/comics/comics_page.dart';
import 'package:cc_comic/views/comics/ios_comics_browser.dart';
import 'package:cc_comic/views/comics/ios_comics_list.dart';
import 'package:cc_comic/widgets/error_page.dart';
import 'package:cc_comic/widgets/ios/ios_menu_button.dart';
import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';

class Comics extends StatelessWidget {
  const Comics({
    super.key,
    this.t,
    this.c,
    this.a,
    this.ct,
    this.ca,
    this.navigationTitle,
    this.fetch = fetchComics,
    this.nativeBuilder,
  });

  final Future<ComicsResponse> Function(ComicsPayload) fetch;
  @visibleForTesting
  final IosComicsListBuilder? nativeBuilder;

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

  String? get categoryTitle {
    final name = c?.trim();
    return name == null || name.isEmpty ? null : name;
  }

  String get title =>
      categoryTitle ?? navigationTitle ?? t ?? a ?? ct ?? ca ?? '最近更新';

  @override
  Widget build(BuildContext context) => Platform.isIOS || nativeBuilder != null
      ? IosComicsBrowser(
          title: title,
          filter: ComicsPayload(c: c, t: t, a: a, ct: ct, ca: ca),
          fetch: fetch,
          nativeBuilder: nativeBuilder,
        )
      : _LegacyComics(options: this);
}

class _LegacyComics extends StatefulWidget {
  const _LegacyComics({required this.options});

  final Comics options;

  @override
  State<_LegacyComics> createState() => _ComicsState();
}

class _ComicsState extends State<_LegacyComics>
    with RequestMixin, PaginationMixin {
  ComicSortType sortType = ComicSortType.dd;
  int page = 1;
  bool _pageRequestLoading = false;
  int? _failedAppend;

  late final handler = widget.options.fetch.useRequest(
    defaultParams: ComicsPayload(
      c: widget.options.c,
      s: sortType,
      page: page,
      t: widget.options.t,
      ca: widget.options.ca,
      a: widget.options.a,
      ct: widget.options.ct,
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
    if (page >= pages || _failedAppend != null || handler.state.loading) return;
    await _onPageChange(page + 1);
  }

  Future<void> _onPageChange(int page) async {
    final previous = handler.state.data;
    final lastPage = previous?.comics.pages ?? 1;
    if (page < 1 || page > lastPage || _pageRequestLoading) return;
    setState(() {
      _failedAppend = null;
      _pageRequestLoading = true;
    });
    try {
      await handler.run(
        ComicsPayload(
          c: widget.options.c,
          s: sortType,
          page: page,
          t: widget.options.t,
          ca: widget.options.ca,
          a: widget.options.a,
          ct: widget.options.ct,
        ),
      );
      if (!mounted) return;
      if (handler.state.hasError && !pagination && previous != null) {
        // 请求层会在失败时清空数据，追加失败时保留已读内容，只重试失败页。
        _failedAppend = page;
        handler.mutate(previous);
      } else {
        this.page = page;
      }
    } finally {
      if (mounted) setState(() => _pageRequestLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return IosPageScaffold(
      title: widget.options.title,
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
                enabled: !_pageRequestLoading && !handler.state.loading,
              ),
            )
            .toList(),
        onSelected: (id) => _onSortTypeChange(
          ComicSortType.values.firstWhere((type) => type.name == id),
        ),
      ),
      body: switch (handler.state) {
        RequestState(:final data) when data != null => _buildComicList(
          data,
          category: widget.options.categoryTitle,
        ),
        Error() => ErrorPage(
          errorMessage: '漫画加载失败，请检查网络连接',
          onRetry: handler.refresh,
        ),
        _ => const Center(child: CupertinoActivityIndicator()),
      },
    );
  }

  Widget _buildComicList(ComicsResponse data, {required String? category}) {
    final comics = context.filtered(data.comics.docs);
    final retryPage = _failedAppend;
    return ComicsPage(
      comics: comics,
      categoryTotal: category == null ? null : data.comics.total,
      loading: handler.state.loading,
      currentPage: page,
      pages: data.comics.pages,
      pagination: pagination,
      onPageChange: (target) => unawaited(_onPageChange(target)),
      onLoadMore: () => unawaited(loadMore()),
      onRetry: retryPage == null
          ? null
          : () => unawaited(_onPageChange(retryPage)),
      scrollController: pagination ? null : scrollController,
    );
  }

  void _onSortTypeChange(ComicSortType type) {
    if (type == sortType || _pageRequestLoading || handler.state.loading) {
      return;
    }
    setState(() {
      sortType = type;
      page = 1;
      _failedAppend = null;
    });
    handler.mutate(ComicsResponse.empty);
    unawaited(
      handler.run(
        ComicsPayload(
          c: widget.options.c,
          s: type,
          page: 1,
          t: widget.options.t,
          ca: widget.options.ca,
          a: widget.options.a,
          ct: widget.options.ct,
        ),
      ),
    );
  }
}
