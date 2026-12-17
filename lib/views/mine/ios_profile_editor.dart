import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/utils/request/request.dart';
import 'package:cc_comic/widgets/retry_for_image.dart' show cacheManager;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/services.dart';

enum ProfileEditorAction { editAvatar, editSlogan, retry }

ProfileEditorAction? profileEditorAction(Object? value) => value is String
    ? ProfileEditorAction.values
          .where((action) => action.name == value)
          .firstOrNull
    : null;

typedef ProfileEditorField = ({
  String title,
  String value,
  ProfileEditorAction? action,
});

/// Flutter keeps authority over edits. Only values shown by the native screen
/// cross the bridge, never opaque IDs, credentials, API errors or image URLs.
class ProfileEditorSnapshot {
  const ProfileEditorSnapshot({
    required this.signedIn,
    required this.profile,
    this.busy = false,
  });

  final bool signedIn;
  final RequestState<UserProfileResponse> profile;
  final bool busy;

  User? get user => signedIn ? profile.data?.user : null;

  String get status => !signedIn
      ? 'guest'
      : user != null
      ? 'ready'
      : profile.hasError
      ? 'failed'
      : 'loading';

  static String _display(String value) =>
      value.trim().isEmpty ? '未填写' : value.trim();

  List<ProfileEditorField> get fields {
    final value = user;
    if (value == null) return [];
    final birthday = DateTime.tryParse(value.birthday);
    return [
      (title: '昵称', value: _display(value.name), action: null),
      (title: '哔咔账号', value: _display(value.email), action: null),
      (
        title: '出生日期',
        value: birthday?.toIso8601String().split('T').first ?? '未填写',
        action: null,
      ),
      (title: '类别', value: _display(value.characters.join('、')), action: null),
      (
        title: '自我介绍',
        value: _display(value.slogan),
        action: ProfileEditorAction.editSlogan,
      ),
    ];
  }

  bool accepts(ProfileEditorAction action) =>
      !busy &&
      switch (action) {
        ProfileEditorAction.retry => status == 'failed',
        ProfileEditorAction.editAvatar ||
        ProfileEditorAction.editSlogan => status == 'ready',
      };

  Map<String, Object> arguments({
    required bool dark,
    bool rtl = false,
    Uint8List? avatar,
  }) => {
    'status': status,
    'dark': dark,
    'rtl': rtl,
    'busy': busy,
    if (user case final value?) ...{
      'name': value.name.trim().isNotEmpty ? value.name.trim() : '个人头像',
      'avatar': ?avatar,
      'fields': [
        for (final field in fields)
          {
            'title': field.title,
            'value': field.value,
            if (field.action case final action?) 'action': action.name,
          },
      ],
    },
  };
}

class IosProfileEditor extends StatefulWidget {
  const IosProfileEditor({
    super.key,
    required this.snapshot,
    required this.onAction,
  });

  final ProfileEditorSnapshot snapshot;
  final Future<void> Function(ProfileEditorAction) onAction;

  @override
  State<IosProfileEditor> createState() => _IosProfileEditorState();
}

class _IosProfileEditorState extends State<IosProfileEditor> {
  MethodChannel? _channel;
  Map<String, Object>? _lastSent;
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;
  (String, String, String)? _photoSource;
  Uint8List? _avatar;
  int _photoRevision = 0;

  Map<String, Object> get _arguments => widget.snapshot.arguments(
    dark: CupertinoTheme.brightnessOf(context) == Brightness.dark,
    rtl: Directionality.of(context) == TextDirection.rtl,
    avatar: _avatar,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPhoto();
    unawaited(_sendUpdate());
  }

  @override
  void didUpdateWidget(covariant IosProfileEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPhoto();
    unawaited(_sendUpdate());
  }

  void _stopPhoto() {
    final listener = _imageListener;
    if (listener != null) _imageStream?.removeListener(listener);
    _imageListener = null;
    _imageStream = null;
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
    final revision = ++_photoRevision;
    _avatar = null;
    if (source == null) return;

    final provider = ResizeImage(
      CachedNetworkImageProvider(
        source.$2,
        cacheManager: cacheManager,
        cacheKey: source.$3,
      ),
      width: 192,
      height: 192,
      policy: ResizeImagePolicy.fit,
      allowUpscaling: false,
    );
    final stream = provider.resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener(
      (info, _) => unawaited(_receivePhoto(revision, info)),
      onError: (Object _, StackTrace? _) {
        if (_photoRevision == revision) _stopPhoto();
      },
    );
    _imageStream = stream;
    _imageListener = listener;
    stream.addListener(listener);
  }

  Future<void> _receivePhoto(int revision, ImageInfo info) async {
    if (_photoRevision == revision) _stopPhoto();
    try {
      final data = await info.image.toByteData(format: ui.ImageByteFormat.png);
      if (!mounted || _photoRevision != revision || data == null) return;
      _avatar = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      await _sendUpdate();
    } catch (_) {
      // Keep the system avatar if the cached image is corrupt.
    } finally {
      info.dispose();
    }
  }

  Future<void> _sendUpdate() async {
    final channel = _channel;
    if (!mounted || channel == null) return;
    final args = _arguments;
    if (mapEquals(args, _lastSent)) return;
    _lastSent = args;
    try {
      await channel.invokeMethod<void>('update', args);
    } on MissingPluginException {
      // The platform view can be torn down while this route is leaving.
    } on PlatformException {
      if (_channel == channel) _lastSent = null;
    }
  }

  void _onCreated(int id) {
    if (!mounted) return;
    _channel?.setMethodCallHandler(null);
    final channel = MethodChannel('cc_comic/profile_editor/$id');
    _channel = channel;
    _lastSent = null;
    channel.setMethodCallHandler((call) async {
      if (!mounted || _channel != channel || call.method != 'action') return;
      final action = profileEditorAction(call.arguments);
      if (action != null && widget.snapshot.accepts(action)) {
        await widget.onAction(action);
      }
    });
    unawaited(_sendUpdate());
  }

  @override
  void dispose() {
    _stopPhoto();
    _channel?.setMethodCallHandler(null);
    _channel = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UiKitView(
    viewType: 'cc_comic/profile_editor',
    creationParams: _arguments,
    creationParamsCodec: const StandardMessageCodec(),
    onPlatformViewCreated: _onCreated,
  );
}
