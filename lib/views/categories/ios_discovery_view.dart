import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:cc_comic/views/categories/category_item.dart';
import 'package:cc_comic/views/categories/category_navigation.dart';
import 'package:cc_comic/views/home/continue_reading.dart';
import 'package:cc_comic/widgets/retry_for_image.dart' show cacheManager;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

/// The native table emits only item identities. Flutter checks them against the
/// current visible catalog and retains control of all routes.
String? discoveryNativeRoute(
  Object? event,
  List<CategoryShortcut> shortcuts,
  List<CategoryDisplayItem> categories,
) {
  if (event is! Map<Object?, Object?>) return null;
  switch (event['kind']) {
    case 'edit':
      return '/visible_categories';
    case 'shortcut':
      return shortcuts
          .where((item) => item.name == event['key'])
          .firstOrNull
          ?.route;
    case 'category':
      final category = categories
          .where(
            (item) =>
                item.key == event['key'] &&
                item.title == event['title'] &&
                item.enabled,
          )
          .firstOrNull;
      return category == null ? null : categoryComicsRoute(category.title);
    default:
      return null;
  }
}

typedef _Cover = ({String url, String cacheKey});

class IosDiscoverySnapshot {
  const IosDiscoverySnapshot({
    required this.resume,
    required this.shortcuts,
    required this.categories,
    required this.loadingFirstPage,
    required this.loadFailed,
    required this.allCategoriesHidden,
  });

  final HomeResumePresentation resume;
  final List<CategoryShortcut> shortcuts;
  final List<CategoryDisplayItem> categories;
  final bool loadingFirstPage;
  final bool loadFailed;
  final bool allCategoriesHidden;

  String? _token(String url, String cacheKey) =>
      url.isEmpty ? null : Object.hash(url, cacheKey).toString();

  Map<String, Object?> _resumeArguments(HomeResumeCandidate item) {
    final cover = item.comic.thumb;
    final page = '第 ${item.record.pageNo + 1} 页';
    final chapter = item.record.chapterTitle.trim();
    return {
      'title': item.comic.title,
      'progress': chapter.isEmpty ? page : '$chapter · $page',
      'opening': resume.opening,
      'failed': resume.failed,
      if (cover.fileServer.isNotEmpty && cover.path.isNotEmpty)
        'image': _token(cover.url, cover.cacheKey),
    };
  }

  Map<String, Object?> arguments({
    required bool dark,
    required bool rightToLeft,
    required double bottomClearance,
  }) => {
    'dark': dark,
    'rightToLeft': rightToLeft,
    'bottomClearance': bottomClearance,
    if (resume.entry case final entry?) 'resume': _resumeArguments(entry),
    'shortcuts': [
      for (final shortcut in shortcuts)
        {'key': shortcut.name, 'title': shortcut.title},
    ],
    'categories': [
      for (final category in categories)
        {
          'key': category.key,
          'title': category.title,
          'enabled': category.enabled,
          'image': _token(category.imageUrl, category.cacheKey),
        },
    ],
    'loadingFirstPage': loadingFirstPage,
    'loadFailed': loadFailed,
    'allCategoriesHidden': allCategoriesHidden,
  };

  _Cover? _coverFor(Object? token) {
    if (token is! String) return null;
    if (resume.entry case final entry?) {
      final cover = entry.comic.thumb;
      if (cover.fileServer.isNotEmpty &&
          cover.path.isNotEmpty &&
          _token(cover.url, cover.cacheKey) == token) {
        return (url: cover.url, cacheKey: cover.cacheKey);
      }
    }
    for (final category in categories) {
      if (_token(category.imageUrl, category.cacheKey) == token) {
        return (url: category.imageUrl, cacheKey: category.cacheKey);
      }
    }
    return null;
  }
}

/// One native table keeps category touches, scroll, refresh and accessibility
/// in UIKit. Cover bytes are requested only for displayed rows and use the
/// existing Flutter network/cache pipeline rather than a second HTTP client.
class IosDiscoveryView extends StatefulWidget {
  const IosDiscoveryView({
    super.key,
    required this.snapshot,
    required this.bottomClearance,
    required this.scrollRequest,
    required this.onAction,
  });

  final IosDiscoverySnapshot snapshot;
  final double bottomClearance;
  final int scrollRequest;
  final Future<void> Function(Object?) onAction;

  @override
  State<IosDiscoveryView> createState() => _IosDiscoveryViewState();
}

class _IosDiscoveryViewState extends State<IosDiscoveryView> {
  MethodChannel? _channel;
  final _covers = <String, Future<Uint8List?>>{};

  Map<String, Object?> get _arguments => widget.snapshot.arguments(
    dark: CupertinoTheme.brightnessOf(context) == Brightness.dark,
    rightToLeft: Directionality.of(context) == TextDirection.rtl,
    bottomClearance: widget.bottomClearance,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_invoke('update', _arguments));
  }

  @override
  void didUpdateWidget(covariant IosDiscoveryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    unawaited(_invoke('update', _arguments));
    if (oldWidget.scrollRequest != widget.scrollRequest) {
      unawaited(
        _invoke('scrollToTop', !MediaQuery.disableAnimationsOf(context)),
      );
    }
  }

  Future<void> _invoke(String name, Object? value) async {
    final channel = _channel;
    if (!mounted || channel == null) return;
    try {
      await channel.invokeMethod<void>(name, value);
    } on PlatformException catch (error, stack) {
      if (!mounted) return;
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'cc comic native discovery view',
        ),
      );
    }
  }

  Future<Uint8List?> _loadCover(_Cover cover) async {
    final image = ResizeImage(
      CachedNetworkImageProvider(
        cover.url,
        cacheManager: cacheManager,
        cacheKey: cover.cacheKey,
      ),
      width: 144,
      height: 180,
      policy: ResizeImagePolicy.fit,
      allowUpscaling: false,
    );
    final stream = image.resolve(createLocalImageConfiguration(context));
    final decoded = Completer<ImageInfo>();
    final listener = ImageStreamListener(
      (image, _) {
        if (decoded.isCompleted) {
          image.dispose();
        } else {
          decoded.complete(image);
        }
      },
      onError: (Object error, StackTrace? trace) {
        if (!decoded.isCompleted) decoded.completeError(error, trace);
      },
    );
    stream.addListener(listener);
    ImageInfo? coverInfo;
    try {
      final result = coverInfo = await decoded.future.timeout(
        const Duration(seconds: 12),
      );
      final data = await result.image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      return data?.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } catch (_) {
      return null;
    } finally {
      stream.removeListener(listener);
      coverInfo?.dispose();
    }
  }

  Future<Uint8List?> _imageFor(Object? token) async {
    final cover = widget.snapshot._coverFor(token);
    if (token is! String || cover == null) return null;
    if (_covers.length >= 28 && !_covers.containsKey(token)) {
      _covers.remove(_covers.keys.first);
    }
    final result = await _covers.putIfAbsent(token, () => _loadCover(cover));
    if (result == null) _covers.remove(token);
    return mounted ? result : null;
  }

  void _onCreated(int id) {
    if (!mounted) return;
    _channel?.setMethodCallHandler(null);
    final channel = MethodChannel('cc_comic/discovery/$id');
    _channel = channel;
    channel.setMethodCallHandler((call) async {
      if (!mounted) return null;
      switch (call.method) {
        case 'action':
          await widget.onAction(call.arguments);
        case 'cover':
          return _imageFor(call.arguments);
      }
      return null;
    });
    unawaited(_invoke('update', _arguments));
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    _covers.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UiKitView(
    viewType: 'cc_comic/discovery',
    creationParams: _arguments,
    creationParamsCodec: const StandardMessageCodec(),
    onPlatformViewCreated: _onCreated,
  );
}
