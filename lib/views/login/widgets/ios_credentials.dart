import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

/// 一个视图托管两项凭据和主按钮，避免系统填充期间重建或切换输入框。
class IosCredentials extends StatefulWidget {
  const IosCredentials({super.key, required this.onSubmit});

  final Future<bool> Function(String account, String password) onSubmit;

  /// 输入来自同一次提交，而不是分别等待两个 editingChanged 事件。
  Future<bool> handleSubmit(MethodCall call) async {
    final data = call.arguments;
    if (call.method != 'submit' || data is! Map) return false;
    final account = data['account'];
    final password = data['password'];
    if (account is! String ||
        account.trim().isEmpty ||
        password is! String ||
        password.isEmpty) {
      return false;
    }
    return onSubmit(account.trim(), password);
  }

  @override
  State<IosCredentials> createState() => _IosCredentialsState();
}

class _IosCredentialsState extends State<IosCredentials> {
  MethodChannel? _channel;

  Map<String, Object> get _appearance => {
    'dark': CupertinoTheme.brightnessOf(context) == Brightness.dark,
    'tint': CupertinoDynamicColor.resolve(
      CupertinoTheme.of(context).primaryColor,
      context,
    ).toARGB32(),
  };

  Future<void> _send(String method) async {
    final channel = _channel;
    if (channel == null || !mounted) return;
    try {
      await channel.invokeMethod<void>(
        method,
        method == 'update' ? _appearance : null,
      );
    } on MissingPluginException {
      // 在路由退出时，UIKit 可能已先释放对应的视图。
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_send('update'));
  }

  void _connect(int id) {
    if (!mounted) return;
    _channel?.setMethodCallHandler(null);
    final channel = _channel = MethodChannel('cc_comic/credentials/$id');
    channel.setMethodCallHandler((call) async {
      if (!mounted || _channel != channel) return false;
      return widget.handleSubmit(call);
    });
    unawaited(_send('update'));
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    _channel = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = MediaQuery.textScalerOf(context).scale(17);
    final rowHeight = math.max(54.0, body * 1.35 + 24);
    return TapRegion(
      onTapOutside: (_) => unawaited(_send('dismiss')),
      child: SizedBox(
        height: rowHeight * 3 + 20,
        child: UiKitView(
          viewType: 'cc_comic/credentials',
          creationParams: _appearance,
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: _connect,
        ),
      ),
    );
  }
}
