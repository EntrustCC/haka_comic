import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

/// Flutter 负责布局与业务回调，UIKit 提供系统 Liquid Glass 外观和触摸反馈。
class IosGlassButton extends StatefulWidget {
  const IosGlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.systemImage,
    this.prominent = false,
    this.selected = false,
    this.fontSize = 15,
    this.minimumHeight = 44,
    this.iconOnly = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? systemImage;
  final bool prominent;
  final bool selected;
  final double fontSize;
  final double minimumHeight;
  final bool iconOnly;

  @override
  State<IosGlassButton> createState() => _IosGlassButtonState();
}

class _IosGlassButtonState extends State<IosGlassButton> {
  MethodChannel? _channel;

  Map<String, Object?> get _arguments => {
    'label': widget.label,
    'systemImage': widget.systemImage,
    'prominent': widget.prominent,
    'selected': widget.selected,
    'iconOnly': widget.iconOnly,
    'accessibilityLabel': widget.label,
    'enabled': widget.onPressed != null,
    'fontSize': MediaQuery.textScalerOf(context).scale(widget.fontSize),
    'dark': CupertinoTheme.brightnessOf(context) == Brightness.dark,
    'tint': CupertinoDynamicColor.resolve(
      CupertinoTheme.of(context).primaryColor,
      context,
    ).toARGB32(),
  };

  @override
  void didUpdateWidget(covariant IosGlassButton oldWidget) {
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
          library: 'cc comic Liquid Glass button',
        ),
      );
    }
  }

  void _onCreated(int viewId) {
    _channel = MethodChannel('cc_comic/ios_glass_button/$viewId');
    _channel!.setMethodCallHandler((call) async {
      if (call.method == 'pressed' && mounted) widget.onPressed?.call();
    });
    unawaited(_updateNative());
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fontSize = MediaQuery.textScalerOf(context).scale(widget.fontSize);
    final painter = TextPainter(
      text: TextSpan(
        text: widget.label,
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w500),
      ),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    final height = math.max(widget.minimumHeight, painter.height + 20);
    final width = widget.iconOnly
        ? height
        : math.max(
            44.0,
            painter.width +
                32 +
                (widget.systemImage == null ? 0 : fontSize + 10),
          );
    painter.dispose();
    return SizedBox(
      width: width,
      height: height,
      child: Platform.isIOS
          ? UiKitView(
              viewType: 'cc_comic/ios_glass_button',
              creationParams: _arguments,
              creationParamsCodec: const StandardMessageCodec(),
              onPlatformViewCreated: _onCreated,
            )
          : CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              onPressed: widget.onPressed,
              child: Text(widget.label),
            ),
    );
  }
}
