import 'dart:async';

import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/providers/block_provider.dart';
import 'package:cc_comic/utils/common.dart' show formatNumber;
import 'package:cc_comic/utils/log.dart';
import 'package:cc_comic/utils/shared_preferences_util.dart';
import 'package:cc_comic/views/comics/ios_comics_list.dart';
import 'package:cc_comic/views/settings/browse_mode.dart';
import 'package:material_ui/material_ui.dart';

/// Native browsing deliberately does not use the legacy pagination preference:
/// a numbered jump chooses a new starting page for the same scrollable library.
class IosComicsBrowser extends StatefulWidget {
  const IosComicsBrowser({
    super.key,
    required this.title,
    required this.filter,
    required this.fetch,
    this.nativeBuilder,
  });

  final String title;
  final ComicsPayload filter;
  final Future<ComicsResponse> Function(ComicsPayload) fetch;
  final IosComicsListBuilder? nativeBuilder;

  @override
  State<IosComicsBrowser> createState() => _IosComicsBrowserState();
}

typedef _PageRequest = ({int page, bool replaces});

class _IosComicsBrowserState extends State<IosComicsBrowser> {
  static const _displayKey = 'iosCategoryComicBlockMode';
  ComicSortType _sort = ComicSortType.dd;
  late bool _grid;
  int _page = 0;
  int _pages = 0;
  int? _total;
  int _token = 0;
  int _scrollRevision = 0;
  _PageRequest? _loading;
  _PageRequest? _failed;
  final _books = <String, Doc>{};
  Set<String> _newIDs = {};
  Set<String> _visibleIDs = {};

  @override
  void initState() {
    super.initState();
    final settings = SharedPreferencesUtil.prefsWithCache;
    final explicit =
        settings.getString(_displayKey) ?? settings.getString('comicBlockMode');
    _grid =
        explicit == null ||
        ComicBlockMode.fromDisplayName(explicit) == ComicBlockMode.simple;
    unawaited(_request(page: 1, replaces: true));
  }

  @override
  void didUpdateWidget(covariant IosComicsBrowser oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_filterKey(oldWidget.filter) != _filterKey(widget.filter)) {
      _pages = 0;
      _total = null;
      unawaited(_request(page: 1, replaces: true, clear: true));
    }
  }

  (String?, String?, String?, String?, String?) _filterKey(ComicsPayload p) =>
      (p.c, p.t, p.a, p.ca, p.ct);

  Future<void> _request({
    required int page,
    required bool replaces,
    bool clear = false,
  }) async {
    final token = ++_token;
    final filter = widget.filter;
    setState(() {
      _loading = (page: page, replaces: replaces);
      _failed = null;
      if (clear) {
        _page = 0;
        _books.clear();
        _newIDs = {};
        _visibleIDs = {};
      }
    });
    try {
      final result = await widget.fetch(
        ComicsPayload(
          page: page,
          s: _sort,
          c: filter.c,
          t: filter.t,
          a: filter.a,
          ca: filter.ca,
          ct: filter.ct,
        ),
      );
      if (!mounted || token != _token) return;
      setState(() {
        if (replaces) {
          _books.clear();
          _scrollRevision++;
        }
        final added = <String>{};
        for (final book in result.comics.docs) {
          if (book.uid.isEmpty || _books.containsKey(book.uid)) continue;
          _books[book.uid] = book;
          added.add(book.uid);
        }
        _newIDs = added;
        _page = page;
        _pages = result.comics.pages;
        _total = result.comics.total;
        _loading = null;
      });
    } catch (error) {
      if (!mounted || token != _token) return;
      Log.e('Fetch native comics page failed', error: error);
      setState(() {
        _failed = _loading;
        _loading = null;
      });
    }
  }

  bool get _canPrefetch =>
      _loading == null &&
      _failed == null &&
      _page > 0 &&
      _page < _pages &&
      _newIDs.any(_visibleIDs.contains);

  Future<void> _action(String action, Object? value) async {
    switch (action) {
      case 'display':
        if (value != 'grid' && value != 'list') return;
        final grid = value == 'grid';
        if (_grid == grid) return;
        setState(() => _grid = grid);
        await SharedPreferencesUtil.prefsWithCache.setString(
          _displayKey,
          (grid ? ComicBlockMode.simple : ComicBlockMode.detailed).displayName,
        );
      case 'sort':
        final sort = ComicSortType.values
            .where((s) => s.name == value)
            .firstOrNull;
        if (sort == null || sort == _sort) return;
        _sort = sort;
        await _request(page: 1, replaces: true, clear: true);
      case 'page':
        if (value is! int || value < 1 || value > _pages) return;
        if (_loading case (page: final pending, replaces: true)
            when pending == value) {
          return;
        }
        await _request(page: value, replaces: true);
      case 'prefetch':
      case 'loadMore':
        if (value is! Map ||
            value['page'] != _page ||
            value['token'] != _token ||
            _page < 1 ||
            _page >= _pages ||
            _loading != null ||
            _failed != null ||
            (action == 'prefetch' && !_canPrefetch)) {
          return;
        }
        await _request(page: _page + 1, replaces: false);
      case 'retry':
        final failed = _failed;
        if (failed != null && _loading == null) {
          await _request(page: failed.page, replaces: failed.replaces);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = context.filtered(_books.values.toList());
    final map = {for (final book in visible) book.uid: book};
    _visibleIDs = map.keys.toSet();
    return IosComicsList(
      books: map,
      nativeBuilder: widget.nativeBuilder,
      onAction: _action,
      snapshot: {
        'title': widget.title,
        'rows': [
          for (final book in visible)
            {
              'id': book.uid,
              'title': book.title,
              'author': book.author.trim(),
              'image': book.thumb.cacheKey,
              'finished': book.finished,
              'metadata': [
                if (book.finished) '完结',
                if (book.pagesCount > 0) '${book.pagesCount} 页',
                '${formatNumber(book.totalLikes ?? book.likesCount)} 喜欢',
              ].join(' · '),
            },
        ],
        'sort': _sort.name,
        'sorts': [
          for (final sort in ComicSortType.values)
            {'id': sort.name, 'name': sort.title},
        ],
        'grid': _grid,
        'scale': AppConf().scale,
        'page': _page,
        'pages': _pages,
        'total': _total,
        'loading': _loading != null,
        'replacing': _loading?.replaces ?? false,
        'error': _failed != null && _page == 0,
        'failedPage': _failed?.page,
        'failedJump': _failed?.replaces ?? false,
        'canPrefetch': _canPrefetch,
        'scrollRevision': _scrollRevision,
        'token': _token,
      },
    );
  }
}
