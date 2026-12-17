import 'dart:async';

import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/database/local_favorites_helper.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/utils/common.dart' show formatNumber;
import 'package:cc_comic/views/settings/browse_mode.dart';
import 'package:cc_comic/widgets/ios/ios_cached_artwork.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps the existing SQLite store and GoRouter as the only sources of truth.
/// Native controls receive display data and stable IDs, never SQL or file paths
/// supplied by a caller.
class IosFavoritesStore {
  IosFavoritesStore(this._db);

  final LocalFavoritesHelper _db;
  List<LocalFolder> _folders = [];
  Map<String, HistoryDoc> _comics = {};
  int? _selected;

  HistoryDoc? comic(Object? id) => _comics[id];

  Future<Map<String, Object?>> run(String command, Map args) async {
    final folderId = args['folder'];
    final target = _folders.where((f) => f.id == folderId).firstOrNull;
    if (folderId != null && target == null) {
      throw const FormatException('收藏夹已不存在，请重新选择。');
    }
    final name = (args['name'] as String?)?.trim() ?? '';
    var next = _selected;
    switch (command) {
      case 'load':
        break;
      case 'select':
        next = target?.id;
      case 'create':
      case 'rename':
        if (name.isEmpty) throw const FormatException('请输入收藏夹名称。');
        if (_folders.any(
          (f) =>
              f.name.trim() == name &&
              (command == 'create' || f.id != target?.id),
        )) {
          throw const FormatException('已有同名收藏夹，请换个名称。');
        }
        if (command == 'create') {
          if (!await _db.createFolder(name)) {
            throw const FormatException('已有同名收藏夹，请换个名称。');
          }
        } else {
          if (target == null) throw const FormatException('请选择收藏夹。');
          if (target.name != name) {
            await _db.renameFolder(
              RenameFolderPayload(id: target.id, name: name),
            );
          }
        }
      case 'delete':
        if (target == null) throw const FormatException('请选择收藏夹。');
        await _db.deleteFolder(target.id);
        if (next == target.id) next = null;
      case 'sort':
        final ids = (args['ids'] as List).cast<int>();
        if (ids.length != _folders.length ||
            !_folders.every((f) => ids.contains(f.id))) {
          throw const FormatException('收藏夹已变更，请重新排序。');
        }
        await _db.updateFolderOrder(ids);
      case 'remove':
        final book = comic(args['comic']);
        if (target == null || target.id != _selected || book == null) {
          throw const FormatException('请选择当前收藏夹中的漫画。');
        }
        await _db.removeComicFromFolder(book.uid, target.id);
      default:
        throw const FormatException('不支持此操作。');
    }

    final folders = await _db.getFoldersWithCount();
    if (!folders.any((f) => f.id == next)) next = null;
    final books = await _db.getFolderComics(next);
    final total = next == null
        ? books.length
        : await _db.getFavoritedComicCount();
    _folders = folders;
    _selected = next;
    _comics = {for (final b in books) b.uid: b};
    return {
      'total': total,
      'grid': AppConf().comicBlockMode == ComicBlockMode.simple,
      'scale': AppConf().scale,
      'selected': next,
      'folders': [
        for (final folder in folders)
          {'id': folder.id, 'name': folder.name, 'count': folder.comicCount},
      ],
      'comics': [
        for (final b in books)
          {
            'id': b.uid,
            'title': b.title,
            'author': b.author.trim(),
            'tags': [...b.tags, ...b.categories],
            'key': b.thumb.cacheKey,
            'detail': [
              if (b.finished) '完结',
              if (b.pagesCount > 0) '${b.pagesCount} 页',
              '${formatNumber(b.totalLikes ?? b.likesCount)} 喜欢',
            ].join(' · '),
          },
      ],
    };
  }
}

class IosLocalFavorites extends StatefulWidget {
  const IosLocalFavorites({super.key});

  @override
  State<IosLocalFavorites> createState() => _IosLocalFavoritesState();
}

class _IosLocalFavoritesState extends State<IosLocalFavorites> {
  final store = IosFavoritesStore(LocalFavoritesHelper());
  MethodChannel? _channel;
  bool _busy = false;

  Map<String, Object> get _appearance => {
    'dark': Theme.of(context).brightness == Brightness.dark,
    'tint': Theme.of(context).colorScheme.primary.toARGB32(),
  };

  Future<Object?> _handle(MethodCall call) async {
    if (!mounted || ModalRoute.of(context)?.isCurrent == false) return null;
    if (call.method == 'back') {
      await Navigator.maybePop(context);
      return null;
    }
    if (call.method == 'artwork') {
      return cachedArtworkPath(store.comic(call.arguments)?.thumb);
    }
    if (_busy) throw PlatformException(code: 'busy', message: '请稍候重试。');
    _busy = true;
    try {
      final args = call.arguments as Map;
      if (call.method == 'open') {
        final book = store.comic(args['comic']);
        if (book == null) throw const FormatException('找不到这部漫画。');
        await context.push('/details/${book.uid}');
        if (!mounted) return null;
        return await store.run('load', {});
      }
      return await store.run(call.method, args);
    } on FormatException catch (e) {
      throw PlatformException(code: 'invalid', message: e.message);
    } catch (_) {
      throw PlatformException(
        code: 'local_favorites',
        message: '无法读写本地收藏，请重试。',
      );
    } finally {
      _busy = false;
    }
  }

  void _created(int id) {
    if (!mounted) return;
    _channel?.setMethodCallHandler(null);
    final channel = MethodChannel('cc_comic/local_favorites/$id');
    _channel = channel;
    channel.setMethodCallHandler(_handle);
    unawaited(_send(channel, 'ready'));
  }

  Future<void> _send(MethodChannel channel, String command) async {
    try {
      await channel.invokeMethod<void>(command, _appearance);
    } on MissingPluginException {
      if (mounted && channel == _channel) rethrow;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final channel = _channel;
    if (channel != null) unawaited(_send(channel, 'appearance'));
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    _channel = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: false,
    body: UiKitView(
      viewType: 'cc_comic/local_favorites',
      creationParams: _appearance,
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: _created,
    ),
  );
}
