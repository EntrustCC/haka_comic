import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haka_comic/views/reader/state/comic_state.dart';
import 'package:haka_comic/views/reader/utils/image_preload_controller.dart';

// 使用可控的图片流，避免依赖真实磁盘 I/O 和墙钟时间。
class _PendingPage extends ImageStreamCompleter {
  void fail() => reportError(exception: Exception('page failed'), silent: true);
}

void main() {
  final pages = <int, _PendingPage>{};
  late ImagePreloadController<int> controller;
  final requested = <int>[];
  Future<void> prepare(WidgetTester tester) async {
    requested.clear();
    pages.clear();
    await tester.pumpWidget(const SizedBox());
    controller = ImagePreloadController<int>(
      context: tester.element(find.byType(SizedBox)),
      items: List.generate(16, (i) => i),
      maxPreloadCount: 2,
      type: ReaderType.local,
      urlResolver: (index) {
        requested.add(index);
        final path = '/comic-test/page-$index.jpg';
        final key = FileImage(File(path));
        imageCache.putIfAbsent(key, () => pages[index] = _PendingPage());
        return path;
      },
    );
    addTearDown(controller.dispose);
  }

  testWidgets(
    'continuous scrolling within a tall page cannot starve preloading',
    (tester) async {
      await prepare(tester);
      for (var i = 0; i < 10; i++) {
        controller.onAnchorChanged([3, 4]);
        await tester.pump(const Duration(milliseconds: 10));
      }
      expect(requested, [5, 6]);
    },
  );

  testWidgets('backward scrolling prioritizes the nearest unseen pages', (
    tester,
  ) async {
    await prepare(tester);
    controller.onAnchorChanged([9]);
    controller.onAnchorChanged([7]);
    controller.onAnchorChanged([7]);
    await tester.pump(const Duration(milliseconds: 55));
    expect(requested, [6, 5]);
  });

  testWidgets(
    'inactive readers defer work and memory warnings cancel pending pages',
    (tester) async {
      await prepare(tester);
      controller.onAnchorChanged([2]);
      controller.setActive(false);
      controller.onAnchorChanged([6]);
      await tester.pump(const Duration(milliseconds: 70));
      expect(requested, isEmpty);
      controller.setActive(true);
      await tester.pump(const Duration(milliseconds: 55));
      expect(requested, [7, 8]);
      controller.onAnchorChanged([9]);
      controller.clearPreloads();
      await tester.pump(const Duration(milliseconds: 55));
      expect(requested, [7, 8]);
      controller.onAnchorChanged([9]);
      await tester.pump(const Duration(milliseconds: 55));
      expect(requested, [7, 8, 10, 11]);
    },
  );

  testWidgets('a failed preload can run again after revisiting a page', (
    tester,
  ) async {
    await prepare(tester);
    controller.onAnchorChanged([2]);
    await tester.pump(const Duration(milliseconds: 55));
    expect(requested, [3, 4]);
    pages[3]!.fail();
    pages[4]!.fail();
    await tester.pump();
    controller.onAnchorChanged([1]);
    controller.onAnchorChanged([2]);
    await tester.pump(const Duration(milliseconds: 55));
    expect(requested, [3, 4, 3, 4]);
  });
}
