import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show Factory;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

enum IosHomeBarKind { navigation, tabs }

/// 首页原生栏只派发导航事件，页面状态与路由仍由 Flutter 持有。
class IosHomeBar extends StatefulWidget {
  const IosHomeBar({
    super.key,
    required this.kind,
    required this.selectedIndex,
    required this.onSelected,
    required this.onAction,
  });

  final IosHomeBarKind kind;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final ValueChanged<String> onAction;

  @override
  State<IosHomeBar> createState() => _IosHomeBarState();
}

class _IosHomeBarState extends State<IosHomeBar> {
  MethodChannel? _channel;

  Map<String, Object?> get _arguments => {
    'kind': widget.kind.name,
    'title': widget.selectedIndex == 0 ? '分类' : '我的',
    'selectedIndex': widget.selectedIndex,
    'dark': CupertinoTheme.brightnessOf(context) == Brightness.dark,
    'tint': CupertinoDynamicColor.resolve(
      CupertinoTheme.of(context).primaryColor,
      context,
    ).toARGB32(),
  };

  @override
  void didUpdateWidget(covariant IosHomeBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    unawaited(_updateNative());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_updateNative());
  }

  Future<void> _updateNative() async {
    final channel = _channel;
    if (channel == null || !mounted) return;
    try {
      await channel.invokeMethod<void>('update', _arguments);
    } on PlatformException catch (error, stack) {
      if (!mounted) return;
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'cc comic iOS home bar',
        ),
      );
    }
  }

  void _onCreated(int viewId) {
    _channel = MethodChannel('cc_comic/ios_home_bar/$viewId');
    _channel!.setMethodCallHandler((call) async {
      if (!mounted) return;
      if (call.method == 'selected' && call.arguments is int) {
        final index = call.arguments as int;
        if (index >= 0 && index < 2) widget.onSelected(index);
      } else if (call.method == 'action' && call.arguments is String) {
        widget.onAction(call.arguments as String);
      }
    });
    unawaited(_updateNative());
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UiKitView(
    viewType: 'cc_comic/ios_home_bar',
    // The tab bar and the native list overlap. The bar owns touches inside
    // its bounded overlay so UIKit gets touch-down before the glass gesture
    // ends. This changes hit testing, not the bar's visual transparency.
    gestureRecognizers: widget.kind == IosHomeBarKind.tabs
        ? const <Factory<OneSequenceGestureRecognizer>>{
            Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
          }
        : null,
    creationParams: _arguments,
    creationParamsCodec: const StandardMessageCodec(),
    onPlatformViewCreated: _onCreated,
  );
}
