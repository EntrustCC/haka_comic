import 'package:cc_comic/network/models.dart';
import 'package:flutter/services.dart';

/// Uses an opaque original index so repeated chapter titles cannot change the
/// chapter selected by UIKit and no account, reading history, or URL crosses.
class IosReaderChapters {
  static const _channel = MethodChannel('cc_comic/reader_chapters');

  static Future<Chapter?> present({
    required List<Chapter> chapters,
    required Chapter current,
    required bool dark,
    required bool disableAnimations,
    bool newestFirst = false,
  }) async {
    final snapshot = List<Chapter>.of(chapters, growable: false);
    final index = await _channel.invokeMethod<int>('present', {
      'currentIndex': snapshot.indexWhere(
        (chapter) => chapter.uid == current.uid,
      ),
      'newestFirst': newestFirst,
      'dark': dark,
      'disableAnimations': disableAnimations,
      'entries': [
        for (final (index, chapter) in snapshot.indexed)
          {'index': index, 'title': chapter.title, 'order': chapter.order},
      ],
    });
    return index == null || index < 0 || index >= snapshot.length
        ? null
        : snapshot[index];
  }
}
