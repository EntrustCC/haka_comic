import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart' show StandardMessageCodec;
import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/widgets/with_blur.dart';
import 'package:cc_comic/widgets/ios/transparency.dart';

/// 原生背景与悬浮布局必须使用同一平台判断。
bool get usesIosReaderMaterial =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

/// 按需挂载阅读器工具栏背景，收起动画结束后释放平台视图或模糊层。
///
/// - [active] 为 true 时立即启用 [WithBlur]；
/// - [active] 从 true 变为 false 后，等待 [retainDuration]（通常等于外层隐藏
///   动画时长）再真正卸掉 [BackdropFilter]，避免动画中途模糊突然消失；
/// - [active] 为 false 且冷却期已过时，直接返回 [child]，从而短路掉
///   [BackdropFilter] 的全屏背景采样开销。
class DeferredBlur extends StatefulWidget {
  const DeferredBlur({
    super.key,
    required this.active,
    required this.child,
    this.blur = 15.0,
    this.borderRadius = BorderRadius.zero,
    this.retainDuration = const Duration(milliseconds: 250),
    this.suppressPlatformView = false,
  });

  final bool active;
  final Widget child;
  final double blur;
  final BorderRadius borderRadius;
  final Duration retainDuration;
  final bool suppressPlatformView;

  @override
  State<DeferredBlur> createState() => _DeferredBlurState();
}

class _DeferredBlurState extends State<DeferredBlur> {
  late bool _blurActive = widget.active;
  Timer? _timer;

  @override
  void didUpdateWidget(covariant DeferredBlur oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active) {
      _timer?.cancel();
      _timer = null;
      if (!_blurActive) {
        setState(() => _blurActive = true);
      }
    } else if (_blurActive) {
      _timer?.cancel();
      _timer = Timer(widget.retainDuration, () {
        if (!mounted) return;
        setState(() => _blurActive = false);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_blurActive) return widget.child;
    final surface = Theme.of(context).colorScheme.surface;
    final obscured =
        usesIosReaderMaterial &&
        (widget.suppressPlatformView ||
            ModalRoute.isCurrentOf(context) == false);
    if (ReduceTransparency.of(context) || obscured) {
      return ClipRRect(
        borderRadius: widget.borderRadius,
        child: ColoredBox(color: surface, child: widget.child),
      );
    }
    if (usesIosReaderMaterial) {
      final dark = Theme.of(context).brightness == Brightness.dark;
      final radius = widget.borderRadius.topLeft.x;
      return Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: IgnorePointer(
              child: _ReaderMaterial(
                key: ValueKey((dark, radius)),
                dark: dark,
                radius: radius,
              ),
            ),
          ),
          widget.child,
        ],
      );
    }
    return WithBlur(
      blur: widget.blur,
      borderRadius: widget.borderRadius,
      child: ColoredBox(
        color: surface.withValues(alpha: 0.90),
        child: widget.child,
      ),
    );
  }
}

/// 在原生背景准备好之前先显示实色，避免标题直接叠在漫画上。
class _ReaderMaterial extends StatefulWidget {
  const _ReaderMaterial({super.key, required this.dark, required this.radius});

  final bool dark;
  final double radius;

  @override
  State<_ReaderMaterial> createState() => _ReaderMaterialState();
}

class _ReaderMaterialState extends State<_ReaderMaterial> {
  bool _ready = false;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      UiKitView(
        viewType: 'cc_comic/reader_material',
        creationParams: {'dark': widget.dark, 'radius': widget.radius},
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: (_) {
          if (mounted) setState(() => _ready = true);
        },
      ),
      if (!_ready)
        DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        ),
    ],
  );
}
