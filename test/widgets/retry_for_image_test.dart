import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haka_comic/widgets/retry_for_image.dart';

class _Frames extends ImageStreamCompleter {
  void send(ImageInfo info) => setImage(info);
  void fail() =>
      reportError(exception: Exception('test image failed'), silent: true);
}

class _Source extends ImageProvider<_Source> {
  final eviction = Completer<bool>();
  final frames = _Frames();
  int resolutions = 0;

  @override
  Future<_Source> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  void resolveStreamForKey(
    ImageConfiguration configuration,
    ImageStream stream,
    _Source key,
    ImageErrorListener handleError,
  ) {
    resolutions++;
    stream.setCompleter(frames);
  }

  @override
  Future<bool> evict({
    ImageCache? cache,
    ImageConfiguration configuration = ImageConfiguration.empty,
  }) => eviction.future;
}

void main() {
  testWidgets(
    'image listeners release every frame without rebuilding on animation',
    (tester) async {
      final provider = _Source();
      final image = (await tester.runAsync(
        () => createTestImage(cache: false),
      ))!;
      addTearDown(image.dispose);
      var builds = 0;
      var resolved = 0;
      await tester.pumpWidget(
        RetryForImage(
          imageProvider: provider,
          onImageResolved: (info) {
            expect(info.image.debugDisposed, isFalse);
            resolved++;
          },
          builder: (_, status) {
            builds++;
            return const SizedBox();
          },
        ),
      );
      provider.frames.send(ImageInfo(image: image.clone()));
      await tester.pump();
      final initialBuilds = builds;
      provider.frames.send(ImageInfo(image: image.clone()));
      await tester.pump();
      expect(image.debugGetOpenHandleStackTraces(), hasLength(2));
      expect(resolved, 1);
      expect(builds, initialBuilds);
      await tester.pumpWidget(const SizedBox());
      expect(image.debugGetOpenHandleStackTraces(), hasLength(1));
    },
  );

  testWidgets('an old eviction cannot subscribe twice to a new image', (
    tester,
  ) async {
    final old = _Source();
    final replacement = _Source();
    Widget show(_Source source) => RetryForImage(
      imageProvider: source,
      retryDelay: const Duration(milliseconds: 20),
      builder: (_, status) => const SizedBox(),
    );
    await tester.pumpWidget(show(old));
    old.frames.fail();
    await tester.pump(const Duration(milliseconds: 21));
    await tester.pumpWidget(show(replacement));
    old.eviction.complete(true);
    await tester.pump();
    expect(replacement.resolutions, 1);
  });
}
