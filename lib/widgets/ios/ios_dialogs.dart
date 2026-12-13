import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

/// 系统确认弹窗。平台层只返回选择，业务动作仍由调用方执行。
class IosDialogs {
  const IosDialogs._();

  static const _channel = MethodChannel('cc_comic/ios_ui');

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    String? message,
    String confirmLabel = '确定',
    bool destructive = false,
  }) async {
    if (Platform.isIOS) {
      return await _channel.invokeMethod<bool>('confirm', {
            'title': title,
            'message': message,
            'confirmLabel': confirmLabel,
            'destructive': destructive,
            'dark': CupertinoTheme.brightnessOf(context) == Brightness.dark,
          }) ??
          false;
    }
    return await showCupertinoDialog<bool>(
          context: context,
          builder: (context) => CupertinoAlertDialog(
            title: Text(title),
            content: message == null ? null : Text(message),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('取消'),
              ),
              CupertinoDialogAction(
                isDefaultAction: !destructive,
                isDestructiveAction: destructive,
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(confirmLabel),
              ),
            ],
          ),
        ) ??
        false;
  }
}
