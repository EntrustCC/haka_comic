import 'dart:async';

import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/network/http.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/providers/block_provider.dart';
import 'package:cc_comic/utils/common.dart';
import 'package:cc_comic/views/settings/browse_mode.dart';
import 'package:cc_comic/widgets/ios/ios_cached_artwork.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

typedef RankAction = Future<Object?> Function(String method, Object? value);
typedef RankBuilder = Widget Function(
  Map<String, Object?> state,
  RankAction callback,
);

/// The ranking endpoints return a single list per time range. Cache requests
/// separately so a late response never replaces a different selected tab.
class IosRankPage extends StatefulWidget {
  const IosRankPage({
    super.key,
    this.fetchComics = fetchComicRank,
    this.fetchKnights = fetchKnightRank,
    this.nativeBuilder,
  });

  final Future<ComicRankResponse> Function(ComicRankPayload) fetchComics;
  final Future<KnightRankResponse> Function() fetchKnights;
  @visibleForTesting
  final RankBuilder? nativeBuilder;

  @override
  State<IosRankPage> createState() => _IosRankPageState();
}

class _IosRankPageState extends State<IosRankPage> {
  static const _ranges = [
    ComicRankType.H24,
    ComicRankType.D7,
    ComicRankType.D30,
  ];
  static const _knight = 3;
  final _comics = <int, List<Doc>>{};
  List<User>? _knights;
  final _pending = <int>{};
  final _failed = <int>{};
  int _tab = 0;
  bool _opening = false;
  MethodChannel? _channel;
  late Map<String, Object?> _state;
  Map<String, ImageDetail?> _visible = {};

  @override
  void initState() {
    super.initState();
    unawaited(_load(_tab));
  }

  Future<void> _load(int tab) async {
    if (!_pending.add(tab)) return;
    _failed.remove(tab);
    try {
      if (tab == _knight) {
        _knights = (await widget.fetchKnights()).users;
      } else {
        _comics[tab] = (await widget.fetchComics(
          ComicRankPayload(type: _ranges[tab]),
        )).comics;
      }
    } catch (_) {
      _failed.add(tab);
    } finally {
      _pending.remove(tab);
      if (mounted && _tab == tab) setState(() {});
    }
  }

  Future<Object?> _perform(String method, Object? value) async {
    if (!mounted || ModalRoute.of(context)?.isCurrent == false) return null;
    switch (method) {
      case 'back':
        if (!_opening) unawaited(Navigator.maybePop(context));
      case 'tab':
        if (value is! int || value < 0 || value > _knight || value == _tab) {
          return null;
        }
        setState(() {
          _tab = value;
          _visible = {};
        });
        if (value == _knight ? _knights == null : !_comics.containsKey(value)) {
          await _load(value);
        }
      case 'refresh':
      case 'retry':
        if (value != _tab || _pending.contains(_tab)) return null;
        final request = _load(_tab);
        setState(() {});
        await request;
      case 'cover':
        if (value is String && _visible.containsKey(value)) {
          return cachedArtworkPath(_visible[value]);
        }
      case 'open':
        if (_opening ||
            value is! String ||
            value.isEmpty ||
            !_visible.containsKey(value)) {
          return null;
        }
        _opening = true;
        final id = Uri.encodeComponent(value);
        unawaited(
          context
              .push(_tab == _knight ? '/comics?ca=$id' : '/details/$id')
              .whenComplete(() {
                _opening = false;
              }),
        );
    }
    return null;
  }

  void _created(int id) {
    if (!mounted) return;
    _channel?.setMethodCallHandler(null);
    _channel = MethodChannel('cc_comic/rank/$id')
      ..setMethodCallHandler((call) => _perform(call.method, call.arguments));
    unawaited(_sync());
  }

  Future<void> _sync() async {
    final channel = _channel;
    if (channel == null) return;
    try {
      await channel.invokeMethod<void>('update', _state);
    } on MissingPluginException {
      if (mounted && channel == _channel) rethrow;
    }
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    _channel = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final docs = context.filtered(_comics[_tab] ?? const <Doc>[]);
    final users = _knights ?? const <User>[];
    final knights = _tab == _knight;
    _visible = knights
        ? {for (final user in users) user.id: user.avatar}
        : {for (final doc in docs) doc.uid: doc.thumb};
    final rows = knights
        ? [
            for (final user in users)
              {
                'id': user.id,
                'title': user.name,
                'image': user.avatar?.cacheKey ?? '',
                'subtitle': [
                  'Lv.${user.level}',
                  if (user.title.isNotEmpty) user.title,
                  '${user.comicsUploaded} 本作品',
                ].join(' · '),
                'detail': user.slogan,
              },
          ]
        : [
            for (final doc in docs)
              {
                'id': doc.uid,
                'title': doc.title,
                'image': doc.thumb.cacheKey,
                'subtitle': doc.author.trim(),
                'detail': [
                  if (doc.finished) '完结',
                  if (doc.pagesCount > 0) '${doc.pagesCount} 页',
                  '${formatNumber(doc.totalLikes ?? doc.likesCount)} 喜欢',
                ].join(' · '),
                'finished': doc.finished,
                'spokenViews': '${formatNumber(doc.totalViews)} 浏览',
              },
          ];
    _state = {
      'tab': _tab,
      'rows': rows,
      'loading': _pending.contains(_tab),
      'error': _failed.contains(_tab),
      'dark': Theme.of(context).brightness == Brightness.dark,
      'tint': Theme.of(context).colorScheme.primary.toARGB32(),
      'grid': !knights && AppConf().comicBlockMode == ComicBlockMode.simple,
      'scale': AppConf().scale,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_sync());
    });
    return Scaffold(
      body:
          widget.nativeBuilder?.call(_state, _perform) ??
          UiKitView(
            viewType: 'cc_comic/rank',
            creationParams: _state,
            creationParamsCodec: const StandardMessageCodec(),
            onPlatformViewCreated: _created,
          ),
    );
  }
}
