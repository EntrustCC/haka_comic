import 'dart:async';
import 'dart:math' as math;

import 'package:cc_comic/views/reader/providers/reader_provider.dart';
import 'package:cc_comic/views/reader/widgets/reader_sheets.dart';
import 'package:cc_comic/widgets/ios/transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// In a narrow or large-text layout, the scrubber gets its own full-width row.
class ReaderBottomGeometry {
  const ReaderBottomGeometry({
    required this.width,
    required this.textScale,
    required this.pages,
  });

  final double width;
  final double textScale;
  final int pages;

  bool get stackLabels => textScale >= 1.4;
  bool get separateScrubber => pages > 1 && (width < 326 || stackLabels);
  double get height =>
      104.0 +
      (separateScrubber ? 44 : 0) +
      (stackLabels ? math.max(22.0, (textScale - 1) * 32.0) : 0);
}

int? readerToolbarIndex(Object? value, int count) {
  if (value is! num ||
      !value.isFinite ||
      value < 0 ||
      value >= count ||
      value != value.truncate()) {
    return null;
  }
  return value.toInt();
}

class IosReaderBottom extends StatefulWidget {
  const IosReaderBottom({
    super.key,
    required this.geometry,
    required this.vsync,
    required this.actionContext,
  });

  final ReaderBottomGeometry geometry;
  final TickerProvider vsync;
  // The platform view is unmounted before presenting a UIKit sheet.
  final BuildContext actionContext;

  @override
  State<IosReaderBottom> createState() => _IosReaderBottomState();
}

class _IosReaderBottomState extends State<IosReaderBottom> {
  MethodChannel? _channel;
  Map<String, Object?>? _snapshot;
  int? _preview;

  void _created(int id) {
    if (!mounted) return;
    _channel?.setMethodCallHandler(null);
    final channel = _channel = MethodChannel('cc_comic/reader_bottom/$id');
    channel.setMethodCallHandler((call) async {
      if (!mounted ||
          call.method != 'action' ||
          ModalRoute.isCurrentOf(context) == false) {
        return;
      }
      final arguments = call.arguments;
      if (arguments is! Map) return;
      final reader = context.reader;
      final anchor = widget.actionContext;
      if (!anchor.mounted) return;
      switch (arguments['id']) {
        case 'scrub':
          final index = readerToolbarIndex(arguments['page'], reader.pageCount);
          if (index != null && index != _preview) {
            setState(() => _preview = index);
          }
        case 'scrubEnd':
          final index = readerToolbarIndex(arguments['page'], reader.pageCount);
          if (_preview != null) setState(() => _preview = null);
          if (index != null) reader.onSliderChanged(index);
        case 'scrubCancel':
          if (_preview != null) setState(() => _preview = null);
        case 'previous' when !reader.isFirstChapter:
          reader.hideToolbar();
          reader.goPrevious();
        case 'next' when !reader.isLastChapter:
          reader.hideToolbar();
          reader.goNext();
        case 'page' when reader.images.length > 1:
          unawaited(jumpToReaderPage(anchor));
        case 'chapters':
          unawaited(showChapters(anchor));
        case 'settings':
          unawaited(showReaderSettings(anchor));
        case 'tools':
          unawaited(showReaderTools(anchor, widget.vsync));
      }
    });
    unawaited(_sync());
  }

  Future<void> _sync() async {
    final channel = _channel;
    final snapshot = _snapshot;
    if (channel == null || snapshot == null) return;
    try {
      await channel.invokeMethod<void>('update', snapshot);
    } on MissingPluginException {
      if (mounted && channel == _channel) rethrow;
    } on PlatformException catch (error, stack) {
      if (mounted && channel == _channel) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'CC Comic native reader toolbar',
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    _channel = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final index = context.selector((p) => p.pageNo);
    final total = context.selector((p) => p.images.length);
    final count = context.selector((p) => p.pageCount);
    final first = context.selector((p) => p.isFirstChapter);
    final last = context.selector((p) => p.isLastChapter);
    final mode = context.selector((p) => p.readMode);
    final chapter = context.selector((p) => p.chapter.id);
    final selected = _preview != null && _preview! < count ? _preview! : index;
    final range = context.reader.pageRange(selected);
    final next = <String, Object?>{
      'count': count,
      'index': index,
      'pageText': '$range / $total',
      'pageSpeech': '第 $range 页，共 $total 页',
      'canJump': total > 1,
      'previous': !first,
      'next': !last,
      'dark': Theme.of(context).brightness == Brightness.dark,
      'opaque': ReduceTransparency.of(context),
      'separate': widget.geometry.separateScrubber,
      'stackLabels': widget.geometry.stackLabels,
      'chapter': chapter,
      'mode': mode.name,
    };
    final changed = !mapEquals(next, _snapshot);
    _snapshot = next;
    if (changed && _channel != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(_snapshot, next)) unawaited(_sync());
      });
    }
    return UiKitView(
      viewType: 'cc_comic/reader_bottom',
      creationParams: next,
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: _created,
      gestureRecognizers: {
        const Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
      },
    );
  }
}
