import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cc_comic/database/history_helper.dart';
import 'package:cc_comic/network/http.dart';
import 'package:cc_comic/providers/user_provider.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/utils/log.dart';
import 'package:cc_comic/utils/request/request.dart';
import 'package:cc_comic/views/mine/mine_menu_row.dart';

class MineCount {
  const MineCount({this.value, this.loading = false, this.failed = false});

  final int? value;
  final bool loading;
  final bool failed;

  Widget? accessory(Future<void> Function() refresh) => failed
      ? _Retry(onRetry: refresh)
      : loading && value == null
      ? const CupertinoActivityIndicator()
      : null;
}

typedef MineCountBuilder = Widget Function(
  BuildContext context,
  MineCount count,
  Future<void> Function() refresh,
);

class HistoryComics extends StatelessWidget {
  const HistoryComics({super.key});

  @override
  Widget build(BuildContext context) => MineHistoryCount(
    builder: (context, count, refresh) => MineMenuRow(
      title: '最近浏览',
      icon: CupertinoIcons.clock,
      route: '/history',
      value: count.value?.toString(),
      accessory: count.accessory(refresh),
    ),
  );
}

class MineHistoryCount extends StatefulWidget {
  const MineHistoryCount({super.key, required this.builder});
  final MineCountBuilder builder;

  @override
  State<MineHistoryCount> createState() => _MineHistoryCountState();
}

class _MineHistoryCountState extends State<MineHistoryCount> {
  final _helper = HistoryHelper();
  MineCount _count = const MineCount(loading: true);
  int _request = 0;

  Future<void> _refresh() async {
    final request = ++_request;
    try {
      final count = await _helper.count();
      if (!mounted || request != _request) return;
      setState(() => _count = MineCount(value: count));
    } catch (error, stack) {
      Log.e('Fetch history count failed', error: error, stackTrace: stack);
      if (!mounted || request != _request) return;
      setState(() => _count = MineCount(value: _count.value, failed: true));
    }
  }

  @override
  void initState() {
    super.initState();
    _refresh();
    _helper.addListener(_refresh);
  }

  @override
  void dispose() {
    _helper.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _count, _refresh);
}

class FavoritePreview extends StatelessWidget {
  const FavoritePreview({super.key, this.fetch = fetchFavoriteComics});

  final Future<ComicsResponse> Function(UserFavoritePayload) fetch;

  @override
  Widget build(BuildContext context) => MineFavoriteCount(
    fetch: fetch,
    builder: (context, count, refresh) => MineMenuRow(
      title: '收藏漫画',
      icon: CupertinoIcons.star,
      route: '/favorites',
      value: count.value?.toString(),
      accessory: count.accessory(refresh),
    ),
  );
}

class MineFavoriteCount extends StatelessWidget {
  const MineFavoriteCount({
    super.key,
    required this.builder,
    this.fetch = fetchFavoriteComics,
  });

  final MineCountBuilder builder;
  final Future<ComicsResponse> Function(UserFavoritePayload) fetch;

  @override
  Widget build(BuildContext context) {
    final revision = context.userSelector((user) => user.favoritesRevision);
    // Replacing the request state also isolates late responses to the old list.
    return _FavoriteItems(
      key: ValueKey(revision),
      fetch: fetch,
      builder: builder,
    );
  }
}

class _FavoriteItems extends StatefulWidget {
  const _FavoriteItems({super.key, required this.fetch, required this.builder});
  final Future<ComicsResponse> Function(UserFavoritePayload) fetch;
  final MineCountBuilder builder;

  @override
  State<_FavoriteItems> createState() => _FavoriteItemsState();
}

class _FavoriteItemsState extends State<_FavoriteItems> with RequestMixin {
  static UserFavoritePayload get _firstPage =>
      UserFavoritePayload(page: 1, sort: ComicSortType.dd);

  late final _handler = widget.fetch.useRequest(
    defaultParams: _firstPage,
    onSuccess: (data, _) =>
        Log.i('Fetch favorite comics success', data.toString()),
    onError: (e, _) => Log.e('Fetch favorite comics error', error: e),
  );

  @override
  List<RequestHandler> registerHandler() => [_handler];

  @override
  Widget build(BuildContext context) {
    final state = _handler.state;
    return widget.builder(
      context,
      MineCount(
        value: state.data?.comics.total,
        loading: state.shouldLoading,
        failed: state.hasError,
      ),
      () => _handler.run(_firstPage),
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => CupertinoButton(
    padding: EdgeInsets.zero,
    onPressed: onRetry,
    child: const Text('重试', style: TextStyle(fontSize: 15)),
  );
}
