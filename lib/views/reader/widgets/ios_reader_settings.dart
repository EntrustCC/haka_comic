import 'package:cc_comic/views/reader/widgets/reader_settings.dart';
import 'package:flutter/services.dart';

/// UIKit owns presentation and interaction; validated edits stay in Dart.
class IosReaderSettings {
  static const _channel = MethodChannel('cc_comic/reader_settings');
  static int _nextSession = 0;

  static Future<void> present(
    ReaderSettingsModel model, {
    required bool dark,
    required bool disableAnimations,
    required bool Function() isActive,
  }) async {
    final session = ++_nextSession;
    final events = MethodChannel('cc_comic/reader_settings/$session');
    void apply(Object? id, Object? value) {
      if (id is String && isActive()) model.change(id, value);
    }

    events.setMethodCallHandler((call) async {
      if (call.method == 'changed' && call.arguments is Map) {
        final args = call.arguments as Map;
        apply(args['id'], args['value']);
      }
    });

    try {
      final finalEdits = await _channel.invokeMapMethod<Object?, Object?>(
        'present',
        {
          'session': session,
          'dark': dark,
          'disableAnimations': disableAnimations,
          'groups': model.snapshot(),
        },
      );
      // Reconcile the final state even if a live message was still queued.
      finalEdits?.forEach(apply);
    } finally {
      events.setMethodCallHandler(null);
    }
  }
}
