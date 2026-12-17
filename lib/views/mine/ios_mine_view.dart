import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/utils/request/request.dart';
import 'package:cc_comic/views/mine/reading_library.dart';
import 'package:cc_comic/widgets/retry_for_image.dart' show cacheManager;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/services.dart';

/// Swift may report only these actions. Paths and authorization stay in Flutter.
enum IosMineAction {
  profile,
  signIn,
  history,
  favorites,
  localFavorites,
  downloads,
  comments,
  notifications,
  settings,
  about,
  refresh,
  retryProfile;

  String? destination({required bool signedIn}) => switch (this) {
    profile => signedIn ? '/personal_editor' : '/login',
    signIn => '/login',
    history => '/history',
    favorites => signedIn ? '/favorites' : '/login',
    localFavorites => '/local_favorites',
    downloads => '/downloads',
    comments => signedIn ? '/personal_comments' : '/login',
    notifications => signedIn ? '/notifications' : '/login',
    settings => '/settings',
    about => '/about',
    refresh || retryProfile => null,
  };
}

IosMineAction? mineNativeAction(Object? event) => event is String
    ? IosMineAction.values.where((action) => action.name == event).firstOrNull
    : null;

class IosMineSnapshot {
  const IosMineSnapshot({
    required this.signedIn,
    required this.profile,
    required this.history,
    required this.favorites,
  });

  final bool signedIn;
  final RequestState<UserProfileResponse> profile;
  final MineCount history;
  final MineCount favorites;

  User? get user => signedIn ? profile.data?.user : null;

  Map<String, Object?> arguments({
    required bool dark,
    bool rightToLeft = false,
    Uint8List? avatar,
  }) {
    final user = this.user;
    final slogan = user?.slogan.trim() ?? '';
    return {
      'dark': dark,
      'rightToLeft': rightToLeft,
      'signedIn': signedIn,
      'profile': !signedIn
          ? 'guest'
          : user != null
          ? 'ready'
          : profile.hasError
          ? 'failed'
          : 'loading',
      if (user != null) ...{
        'name': user.name.trim().isEmpty ? '我的账号' : user.name.trim(),
        'profileDetail':
            '等级 ${user.level} · 经验 ${user.exp}${slogan.isEmpty ? '' : '\n$slogan'}',
        'avatar': ?avatar,
      },
      'history': history.value,
      'historyLoading': history.loading,
      'historyFailed': history.failed,
      'favorites': signedIn ? favorites.value : null,
      'favoritesLoading': signedIn && favorites.loading,
      'favoritesFailed': signedIn && favorites.failed,
    };
  }
}

/// One UIKit table, no Flutter scrolling wrapper or per-row platform view.
class IosMineView extends StatefulWidget {
  const IosMineView({
    super.key,
    required this.snapshot,
    required this.scrollRequest,
    this.bottomClearance = 0,
    required this.onAction,
  });

  final IosMineSnapshot snapshot;
  final int scrollRequest;
  final double bottomClearance;
  final Future<void> Function(IosMineAction action) onAction;

  @override
  State<IosMineView> createState() => _IosMineViewState();
}

class _IosMineViewState extends State<IosMineView> {
  MethodChannel? _channel;
  Map<String, Object?>? _lastArguments;

  ImageStream? _photoStream;
  ImageStreamListener? _photoListener;
  (String, String, String)? _photoSource;
  Uint8List? _photo;

  Map<String, Object?> get _arguments => {
    ...widget.snapshot.arguments(
      dark: CupertinoTheme.brightnessOf(context) == Brightness.dark,
      rightToLeft: Directionality.of(context) == TextDirection.rtl,
      avatar: _photo,
    ),
    'bottomClearance': widget.bottomClearance,
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPhoto();
    unawaited(_sendUpdate());
  }

  @override
  void didUpdateWidget(covariant IosMineView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPhoto();
    unawaited(_sendUpdate());
    if (oldWidget.scrollRequest != widget.scrollRequest) {
      unawaited(
        _invoke('scrollToTop', !MediaQuery.disableAnimationsOf(context)),
      );
    }
  }

  void _stopPhoto() {
    final listener = _photoListener;
    if (listener != null) _photoStream?.removeListener(listener);
    _photoStream = null;
    _photoListener = null;
  }

  void _syncPhoto() {
    final user = widget.snapshot.user;
    final photo = user?.avatar;
    final source =
        user != null &&
            photo != null &&
            photo.path.isNotEmpty &&
            photo.fileServer.isNotEmpty
        ? (user.id, photo.url, photo.cacheKey)
        : null;
    if (_photoSource == source) return;
    _stopPhoto();
    _photoSource = source;
    _photo = null;
    if (source == null) return;
    final provider = ResizeImage(
      CachedNetworkImageProvider(
        source.$2,
        cacheManager: cacheManager,
        cacheKey: source.$3,
      ),
      width: 144,
      height: 144,
      policy: ResizeImagePolicy.fit,
      allowUpscaling: false,
    );
    final stream = provider.resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener(
      (info, _) => unawaited(_receivePhoto(source, info)),
      onError: (Object error, StackTrace? stack) {
        if (_photoSource == source) _stopPhoto();
        // UIKit retains its system avatar placeholder on an image error.
      },
    );
    _photoStream = stream;
    _photoListener = listener;
    stream.addListener(listener);
  }

  Future<void> _receivePhoto(
    (String, String, String) source,
    ImageInfo info,
  ) async {
    if (_photoSource == source) _stopPhoto();
    try {
      final bytes = await info.image.toByteData(format: ui.ImageByteFormat.png);
      if (!mounted || _photoSource != source || bytes == null) return;
      _photo = bytes.buffer.asUint8List(
        bytes.offsetInBytes,
        bytes.lengthInBytes,
      );
      await _sendUpdate();
    } catch (_) {
      // A failed decode should not prevent viewing the Mine list.
    } finally {
      info.dispose();
    }
  }

  Future<void> _invoke(String method, Object? arguments) async {
    final channel = _channel;
    if (channel == null || !mounted) return;
    try {
      await channel.invokeMethod<void>(method, arguments);
    } on PlatformException catch (error, stack) {
      if (mounted) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'cc comic native Mine view',
          ),
        );
      }
    }
  }

  Future<void> _sendUpdate() async {
    if (_channel == null) return;
    final args = _arguments;
    if (mapEquals(args, _lastArguments)) return;
    _lastArguments = args;
    await _invoke('update', args);
  }

  void _onCreated(int id) {
    if (!mounted) return;
    _channel?.setMethodCallHandler(null);
    final channel = MethodChannel('cc_comic/mine/$id');
    _channel = channel;
    _lastArguments = null;
    channel.setMethodCallHandler((call) async {
      if (call.method != 'action' || !mounted) return;
      final action = mineNativeAction(call.arguments);
      if (action != null) await widget.onAction(action);
    });
    unawaited(_sendUpdate());
  }

  @override
  void dispose() {
    _stopPhoto();
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UiKitView(
    viewType: 'cc_comic/mine',
    creationParams: _arguments,
    creationParamsCodec: const StandardMessageCodec(),
    onPlatformViewCreated: _onCreated,
  );
}
