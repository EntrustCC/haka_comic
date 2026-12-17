import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:volume_button_override/volume_button_override.dart';

/// Keeps real hardware paging but never starts the simulated overlay.
final class ReaderVolumeButtons {
  static const _nativeUi = MethodChannel('cc_comic/ios_ui');

  VolumeButtonController? _controller;
  Future<void> _pending = Future<void>.value();
  int _revision = 0;

  Future<bool> _canListen() async {
    if (!Platform.isIOS && defaultTargetPlatform != TargetPlatform.iOS) {
      return true;
    }
    try {
      return await _nativeUi.invokeMethod<bool>(
            'supportsHardwareVolumePaging',
          ) ==
          true;
    } on MissingPluginException {
      // Without platform confirmation, don't create the simulator's overlay.
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> startListening({
    required ButtonAction volumeUpAction,
    required ButtonAction volumeDownAction,
  }) {
    final revision = ++_revision;
    return _enqueue(() async {
      if (revision != _revision ||
          !await _canListen() ||
          revision != _revision) {
        return false;
      }
      final controller = _controller ??= VolumeButtonController();
      return controller.startListening(
        volumeUpAction: volumeUpAction,
        volumeDownAction: volumeDownAction,
      );
    });
  }

  Future<bool> stopListening() {
    _revision++;
    return _enqueue(() async {
      final controller = _controller;
      return controller == null || await controller.stopListening();
    });
  }

  Future<bool> _enqueue(Future<bool> Function() operation) {
    final next = _pending.then((_) => operation());
    _pending = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }
}
