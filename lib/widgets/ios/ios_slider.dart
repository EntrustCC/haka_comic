import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

/// iOS 直接使用 UISlider，让系统处理玻璃外观、触感和辅助功能。
class IosSlider extends StatefulWidget {
  const IosSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.label,
    required this.valueLabel,
    this.divisions,
  }) : assert(max > min),
       assert(divisions == null || divisions > 0);

  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double>? onChanged;
  final String label;
  final String valueLabel;

  @override
  State<IosSlider> createState() => _IosSliderState();
}

class _IosSliderState extends State<IosSlider> {
  MethodChannel? _channel;

  Map<String, Object?> get _arguments => {
    'value': widget.value.clamp(widget.min, widget.max),
    'min': widget.min,
    'max': widget.max,
    'divisions': widget.divisions,
    'enabled': widget.onChanged != null,
    'label': widget.label,
    'valueLabel': widget.valueLabel,
    'dark': CupertinoTheme.brightnessOf(context) == Brightness.dark,
    'tint': CupertinoTheme.of(context).primaryColor.toARGB32(),
  };

  @override
  void didUpdateWidget(covariant IosSlider oldWidget) {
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
          library: 'cc comic iOS slider',
        ),
      );
    }
  }

  void _onCreated(int viewId) {
    final channel = MethodChannel('cc_comic/ios_slider/$viewId');
    _channel = channel;
    channel.setMethodCallHandler((call) async {
      if (!mounted || call.method != 'changed') return;
      final value = call.arguments;
      if (value is! num || !value.isFinite) return;
      var selected = value.toDouble().clamp(widget.min, widget.max);
      final divisions = widget.divisions;
      if (divisions != null) {
        final index =
            ((selected - widget.min) / (widget.max - widget.min) * divisions)
                .round();
        selected = widget.min + (widget.max - widget.min) * index / divisions;
      }
      // UISlider 使用 Float；在 Dart 边界恢复精度并避免重复写入同一档位。
      if ((selected - widget.value).abs() > 0.000001) {
        widget.onChanged?.call(selected);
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
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    width: double.infinity,
    child: Platform.isIOS
        ? UiKitView(
            viewType: 'cc_comic/ios_slider',
            creationParams: _arguments,
            creationParamsCodec: const StandardMessageCodec(),
            onPlatformViewCreated: _onCreated,
            // 横向拖动交给滑块，纵向拖动仍可滚动设置列表。
            gestureRecognizers: {
              const Factory<HorizontalDragGestureRecognizer>(
                HorizontalDragGestureRecognizer.new,
              ),
            },
          )
        : Semantics(
            label: widget.label,
            value: widget.valueLabel,
            child: CupertinoSlider(
              value: widget.value.clamp(widget.min, widget.max),
              min: widget.min,
              max: widget.max,
              divisions: widget.divisions,
              onChanged: widget.onChanged,
            ),
          ),
  );
}
