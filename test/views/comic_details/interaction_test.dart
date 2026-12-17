import 'package:flutter_test/flutter_test.dart';
import 'package:cc_comic/database/read_record_helper.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/views/comic_details/chapters_list.dart';
import 'package:cc_comic/views/comic_details/description_box.dart';
import 'package:cc_comic/views/comic_details/read_buttons.dart';
import 'package:cc_comic/views/reader/widgets/reader_sheets.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final chapters = List.generate(72, (index) {
    final number = 72 - index;
    return Chapter(
      uid: 'uid$number',
      id: 'id$number',
      title: '第$number章',
      order: number,
      updated_at: '',
    );
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'search the full catalog, resume last chapter and start a new one at scale $scale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 568);
        addTearDown(tester.view.reset);
        final calls = <(String?, int?)>[];
        void read({String? chapterId, int? pageNo}) =>
            calls.add((chapterId, pageNo));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.material(Brightness.light),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  ChaptersList(
                    chapters: chapters,
                    startRead: read,
                    lastChapterId: 'id23',
                    lastPageNo: 12,
                  ),
                  DescriptionBox(description: '长简介测试文字' * 60),
                ],
              ),
              bottomNavigationBar: ComicReadButtons(
                readRecord: ComicReadRecord(
                  cid: 'comic',
                  chapterId: 'id23',
                  chapterTitle: '第23章',
                  pageNo: 12,
                ),
                onStartRead: read,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('第72章'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(ChaptersList),
            matching: find.text('第23章'),
          ),
          findsNothing,
        );
        expect(find.text('第 13 页'), findsOneWidget);
        await tester.tap(find.text('第72章'));
        expect(calls.single, ('id72', null));
        await tester.ensureVisible(find.text('查看全部 72 章'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('查看全部 72 章'));
        await tester.pumpAndSettle();
        expect(find.byType(ChapterSheet), findsOneWidget);
        final savedChapter = find.descendant(
          of: find.byType(ChapterSheet),
          matching: find.text('第23章'),
        );
        expect(savedChapter.hitTestable(), findsOneWidget);
        await tester.enterText(find.byType(EditableText), '23');
        await tester.pumpAndSettle();
        await tester.tap(savedChapter);
        await tester.pumpAndSettle();
        expect(calls.last, ('id23', 12));
        await tester.ensureVisible(find.text('展开全文'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('展开全文'));
        await tester.pumpAndSettle();
        expect(find.text('收起'), findsOneWidget);
        await tester.drag(find.byType(ListView), const Offset(0, -270));
        await tester.pumpAndSettle();
        await tester.tap(find.text('继续阅读'));
        expect(calls.length, 3);
        expect(calls.last, ('id23', 12));
      },
    );
  }
}
