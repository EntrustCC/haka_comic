import 'dart:async';

import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/utils/log.dart';
import 'package:cc_comic/widgets/ios/ios_cached_artwork.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

typedef IosComicsAction = Future<Object?> Function(
  String method,
  Object? value,
);
typedef IosComicsListBuilder = Widget Function(
  Map<String, Object?> snapshot,
  IosComicsAction action,
);

/// Swift owns the entire iOS presentation; the Dart browser is
/// responsible for query parameters, validated pagination and block filtering.
class IosComicsList extends StatefulWidget {
  const IosComicsList({
    super.key,
    required this.snapshot,
    required this.books,
    required this.onAction,
    this.nativeBuilder,
  });

  final Map<String, Object?> snapshot;
  final Map<String, Doc> books;
  final Future<void> Function(String, Object?) onAction;
  final IosComicsListBuilder? nativeBuilder;

  @override
  State<IosComicsList> createState() => _IosComicsListState();
}

class _IosComicsListState extends State<IosComicsList> {
  MethodChannel? _channel;
  bool _opening = false;

  Map<String, Object?> get _snapshot => {
    ...widget.snapshot,
    'dark': Theme.of(context).brightness == Brightness.dark,
    'tint': Theme.of(context).colorScheme.primary.toARGB32(),
  };

  Future<Object?> _onAction(String method, Object? value) async {
    if (!mounted || ModalRoute.isCurrentOf(context) == false) return null;
    switch (method) {
      case 'back':
        if (!_opening) unawaited(Navigator.maybePop(context));
      case 'cover':
        return cachedArtworkPath(widget.books[value]?.thumb);
      case 'open':
        if (value is! String || !widget.books.containsKey(value) || _opening) {
          return null;
        }
        _opening = true;
        unawaited(
          context.push('/details/${Uri.encodeComponent(value)}').whenComplete(
            () {
              _opening = false;
            },
          ),
        );
      case 'sort':
      case 'page':
      case 'retry':
      case 'loadMore':
      case 'prefetch':
      case 'display':
        await widget.onAction(method, value);
    }
    return null;
  }

  void _created(int id) {
    if (!mounted) return;
    _channel?.setMethodCallHandler(null);
    _channel = MethodChannel('cc_comic/comics_list/$id')
      ..setMethodCallHandler((call) => _onAction(call.method, call.arguments));
    unawaited(_sync());
  }

  Future<void> _sync() async {
    final channel = _channel;
    if (channel == null) return;
    try {
      await channel.invokeMethod<void>('update', _snapshot);
    } on PlatformException catch (error, stack) {
      if (mounted && channel == _channel) {
        Log.e(
          'Update native comics list failed',
          error: error,
          stackTrace: stack,
        );
      }
    } on MissingPluginException {
      // UIKit may already have disposed this platform view on route changes.
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_sync());
  }

  @override
  void didUpdateWidget(covariant IosComicsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    unawaited(_sync());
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
    body:
        widget.nativeBuilder?.call(_snapshot, _onAction) ??
        UiKitView(
          viewType: 'cc_comic/comics_list',
          creationParams: _snapshot,
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: _created,
        ),
  );
}
