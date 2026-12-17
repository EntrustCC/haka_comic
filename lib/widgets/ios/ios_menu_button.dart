import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' show Tooltip;

class IosMenuItem {
  const IosMenuItem({
    required this.id,
    required this.title,
    this.systemImage,
    this.selected = false,
    this.destructive = false,
    this.enabled = true,
  });

  final String id;
  final String title;
  final String? systemImage;
  final bool selected;
  final bool destructive;
  final bool enabled;

  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'systemImage': systemImage,
    'selected': selected,
    'destructive': destructive,
    'enabled': enabled,
  };
}

/// iOS 使用 UIButton + UIMenu，菜单的形态与动画由当前系统提供。
class IosMenuButton extends StatefulWidget {
  const IosMenuButton({
    super.key,
    required this.items,
    required this.onSelected,
    this.tooltip = '更多',
    this.systemImage = 'ellipsis',
    this.semanticValue,
    this.icon = CupertinoIcons.ellipsis,
    this.size = 44,
    this.settingsRow,
  });

  final List<IosMenuItem> items;
  final ValueChanged<String> onSelected;
  final String tooltip;
  final String systemImage;
  final String? semanticValue;
  final IconData icon;
  final double size;

  /// A row picker keeps the existing adaptive Flutter labels, but lets a
  /// single UIKit button own the entire row's menu and VoiceOver target.
  final Widget? settingsRow;

  @override
  State<IosMenuButton> createState() => _IosMenuButtonState();
}

class _IosMenuButtonState extends State<IosMenuButton> {
  MethodChannel? _channel;

  Map<String, Object?> get _arguments => {
    'tooltip': widget.tooltip,
    if (widget.settingsRow != null) 'settingsRow': true,
    'systemImage': widget.systemImage,
    'accessibilityValue': widget.semanticValue,
    'dark': CupertinoTheme.brightnessOf(context) == Brightness.dark,
    'tint': CupertinoTheme.of(context).primaryColor.toARGB32(),
    'items': widget.items.map((item) => item.toMap()).toList(),
  };

  @override
  void didUpdateWidget(covariant IosMenuButton oldWidget) {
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
          library: 'cc comic iOS menu',
        ),
      );
    }
  }

  void _onCreated(int viewId) {
    if (!mounted) return;
    final channel = MethodChannel('cc_comic/ios_menu/$viewId');
    _channel = channel;
    if (widget.settingsRow != null) setState(() {});
    channel.setMethodCallHandler((call) async {
      if (call.method == 'selected' && mounted && call.arguments is String) {
        widget.onSelected(call.arguments as String);
      }
    });
    unawaited(_updateNative());
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  Future<void> _showFallback() async {
    final selected = await showCupertinoModalPopup<String>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(widget.tooltip),
        actions: widget.items
            .map(
              (item) => Semantics(
                enabled: item.enabled,
                child: AbsorbPointer(
                  absorbing: !item.enabled,
                  child: CupertinoActionSheetAction(
                    isDefaultAction: item.selected,
                    isDestructiveAction: item.destructive,
                    onPressed: () => Navigator.of(context).pop(item.id),
                    child: Text(
                      item.title,
                      style: item.enabled
                          ? null
                          : TextStyle(
                              color: CupertinoColors.secondaryLabel.resolveFrom(
                                context,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            )
            .toList(),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
      ),
    );
    if (selected != null && mounted) widget.onSelected(selected);
  }

  Widget _nativeMenu() => UiKitView(
    viewType: 'cc_comic/ios_menu',
    creationParams: _arguments,
    creationParamsCodec: const StandardMessageCodec(),
    onPlatformViewCreated: _onCreated,
  );

  @override
  Widget build(BuildContext context) {
    final row = widget.settingsRow;
    if (row != null) {
      if (!Platform.isIOS) return row;
      final ready = _channel != null;
      // Until UIKit has a button, keep the Flutter action sheet reachable.
      // After handoff there is only one tap target and one VoiceOver label.
      return Stack(
        children: [
          ExcludeSemantics(
            excluding: ready,
            child: IgnorePointer(
              ignoring: ready,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 24),
                child: row,
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(ignoring: !ready, child: _nativeMenu()),
          ),
        ],
      );
    }
    return Tooltip(
      message: widget.tooltip,
      child: SizedBox.square(
        dimension: widget.size,
        child: Platform.isIOS
            ? _nativeMenu()
            : CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _showFallback,
                child: Icon(widget.icon, size: 22),
              ),
      ),
    );
  }
}
