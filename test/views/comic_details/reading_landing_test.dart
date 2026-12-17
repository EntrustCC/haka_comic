import 'package:flutter_test/flutter_test.dart';
import 'package:cc_comic/database/read_record_helper.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/views/comic_details/read_buttons.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final (size, brightness) in [
    (const Size(320, 568), Brightness.light),
    (const Size(568, 320), Brightness.dark),
  ]) {
    testWidgets('one primary action preserves actual progress at $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final chapter = '第六话：很长的章节标题，测试大字时页码依然可见' * 2;
      final calls = <(String?, int?)>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.material(brightness),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
              padding: const EdgeInsets.only(bottom: 20),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: const Text('漫画内容'),
            bottomNavigationBar: ComicReadButtons(
              readRecord: ComicReadRecord(
                cid: 'comic',
                chapterId: 'c6',
                chapterTitle: chapter,
                pageNo: 12,
              ),
              onStartRead: ({chapterId, pageNo}) =>
                  calls.add((chapterId, pageNo)),
            ),
          ),
        ),
      );
      final primary = find.text('继续阅读').hitTestable();
      expect(primary, findsOneWidget);
      expect(find.text('从头开始'), findsNothing);
      expect(find.text('第 13 页').hitTestable(), findsOneWidget);
      expect(find.bySemanticsLabel('上次读到：$chapter，第 13 页'), findsOneWidget);
      await tester.tap(primary);
      expect(calls.single, ('c6', 12));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('unread detail starts from the first chapter', (tester) async {
    final calls = <(String?, int?)>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: ComicReadButtons(
            readRecord: null,
            onStartRead: ({chapterId, pageNo}) =>
                calls.add((chapterId, pageNo)),
          ),
        ),
      ),
    );
    expect(find.text('继续阅读'), findsNothing);
    await tester.tap(find.text('开始阅读'));
    expect(calls.single, (null, null));
  });
}
