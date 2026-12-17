import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

typedef NativeSettingAction = void Function(String id, Object? value);
typedef NativeSettingBuilder = Widget Function(
  Map<String, Object?> state,
  NativeSettingAction select,
);

/// One native scroll/navigation hierarchy per route. Flutter retains ownership
/// of the router, trusted destinations, preferences and database operations.
class IosSettingsPage extends StatefulWidget {
  const IosSettingsPage({
    super.key,
    required this.state,
    required this.select,
    this.nativeBuilder,
    this.onRequest,
  });

  final Map<String, Object?> state;
  final NativeSettingAction select;
  final NativeSettingBuilder? nativeBuilder;
  final Future<void> Function(String id)? onRequest;

  @override
  State<IosSettingsPage> createState() => _IosSettingsPageState();
}

class _IosSettingsPageState extends State<IosSettingsPage> {
  MethodChannel? _channel;
  Map<String, Object?> get _state => {
    ...widget.state,
    'dark': Theme.of(context).brightness == Brightness.dark,
    'tint': Theme.of(context).colorScheme.primary.toARGB32(),
  };

  void _select(String id, Object? value) {
    if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
    if (id == 'back') {
      unawaited(Navigator.maybePop(context));
    } else {
      widget.select(id, value);
    }
  }

  void _created(int id) {
    if (!mounted) return;
    _channel?.setMethodCallHandler(null);
    final channel = MethodChannel('cc_comic/settings_page/$id');
    _channel = channel;
    channel.setMethodCallHandler((call) async {
      final args = call.arguments;
      if (call.method == 'request' &&
          args is String &&
          mounted &&
          ModalRoute.of(context)?.isCurrent != false) {
        await widget.onRequest?.call(args);
        return;
      }
      if (call.method == 'selected' && args is Map && args['id'] is String) {
        _select(args['id'] as String, args['value']);
      }
    });
    unawaited(_sync());
  }

  Future<void> _sync() async {
    final channel = _channel;
    if (channel == null) return;
    try {
      await channel.invokeMethod<void>('update', _state);
    } on MissingPluginException {
      // A native route may be torn down while its last update is in flight.
      if (mounted && channel == _channel) rethrow;
    }
  }

  @override
  void didUpdateWidget(covariant IosSettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    unawaited(_sync());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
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
        widget.nativeBuilder?.call(_state, _select) ??
        UiKitView(
          viewType: 'cc_comic/settings_page',
          creationParams: _state,
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: _created,
        ),
  );
}
