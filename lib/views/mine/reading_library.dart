import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/database/history_helper.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/providers/user_provider.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/views/mine/mine_menu_row.dart';

class HistoryComics extends StatefulWidget {
  const HistoryComics({super.key});

  @override
  State<HistoryComics> createState() => _HistoryComicsState();
}

class _HistoryComicsState extends State<HistoryComics> {
  final _helper = HistoryHelper();
  int? _count;
  bool _failed = false;
  int _request = 0;

  Future<void> _refresh() async {
    final request = ++_request;
    try {
      final count = await _helper.count();
      // 本地记录可能连续变化，忽略旧请求及离开页面后的响应。
      if (!mounted || request != _request) return;
      setState(() {
        _count = count;
        _failed = false;
      });
    } catch (error, stack) {
      Log.e('Fetch history count failed', error: error, stackTrace: stack);
      if (!mounted || request != _request) return;
      setState(() => _failed = true);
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
  Widget build(BuildContext context) => MineMenuRow(
    title: '最近浏览',
    icon: CupertinoIcons.clock,
    route: '/history',
    value: _count == null ? null : '$_count',
    accessory: _failed
        ? _Retry(onRetry: _refresh)
        : _count == null
        ? const CupertinoActivityIndicator()
        : null,
  );
}

class FavoritePreview extends StatelessWidget {
  const FavoritePreview({super.key, this.fetch = fetchFavoriteComics});

  final Future<ComicsResponse> Function(UserFavoritePayload) fetch;

  @override
  Widget build(BuildContext context) {
    final revision = context.userSelector((user) => user.favoritesRevision);
    // Replacing the request state also isolates late responses to the old list.
    return _FavoriteItems(key: ValueKey(revision), fetch: fetch);
  }
}

class _FavoriteItems extends StatefulWidget {
  const _FavoriteItems({super.key, required this.fetch});
  final Future<ComicsResponse> Function(UserFavoritePayload) fetch;

  @override
  State<_FavoriteItems> createState() => _FavoriteItemsState();
}

class _FavoriteItemsState extends State<_FavoriteItems> with RequestMixin {
  late final _handler = widget.fetch.useRequest(
    defaultParams: UserFavoritePayload(page: 1, sort: ComicSortType.dd),
    onSuccess: (data, _) =>
        Log.i('Fetch favorite comics success', data.toString()),
    onError: (e, _) => Log.e('Fetch favorite comics error', error: e),
  );

  @override
  List<RequestHandler> registerHandler() => [_handler];

  @override
  Widget build(BuildContext context) {
    final state = _handler.state;
    final count = state.data?.comics.total;
    return MineMenuRow(
      title: '收藏漫画',
      icon: CupertinoIcons.star,
      route: '/favorites',
      value: count == null ? null : '$count',
      accessory: state.error != null
          ? _Retry(onRetry: _handler.refresh)
          : state.shouldLoading
          ? const CupertinoActivityIndicator()
          : null,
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
