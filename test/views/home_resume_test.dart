import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:cc_comic/database/read_record_helper.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/views/home/continue_reading.dart';
import 'package:cc_comic/views/reader/state/comic_state.dart';
import 'package:material_ui/material_ui.dart';

HistoryDoc history(String id, String title) => HistoryDoc.fromJson({
  'id': id,
  '_id': id,
  'title': title,
  'author': '作者',
  'categories': <String>[],
  'tags': <String>[],
  'pagesCount': 200,
  'epsCount': 12,
  'finished': false,
  'thumb': {'fileServer': '', 'path': '', 'originalName': ''},
  'updatedAt': '2025-01-01',
  'createdAt': '2025-01-01',
});

ComicReadRecord recordOf(String id) => ComicReadRecord(
  cid: id,
  chapterId: 'saved',
  pageNo: 6,
  chapterTitle: '第 4 话',
);

Chapter chapter(String id, int order) =>
    Chapter(id: id, uid: id, title: '第 $order 话', order: order, updated_at: '');

void main() {
  late HomeResumeCandidate saved;
  setUp(() {
    saved = HomeResumeCandidate(
      history('saved-comic', '夜行图书馆'),
      recordOf('saved-comic'),
    );
  });

  test(
    'skips recently viewed books unless their exact progress was saved',
    () async {
      final asked = <String>[];
      final result = await loadHomeResumeCandidate(
        loadHistory: () async => [
          history('looked-only', '看过详情'),
          saved.comic,
          history('older', '较旧漫画'),
        ],
        loadRecord: (id) async {
          asked.add(id);
          return id == saved.comic.uid ? saved.record : null;
        },
      );
      expect(asked, ['looked-only', 'saved-comic']);
      expect(result!.comic, same(saved.comic));
      expect(result.record, same(saved.record));
    },
  );

  test('resumes the saved chapter and the raw page without a network request for a completed download', () async {
    final state = await prepareHomeResume(
      saved,
      loadOfflineChapters: (_) async => [
        chapter('saved', 4),
        chapter('previous', 3),
      ],
      loadNetworkChapters: (_) async =>
          fail('must use existing locally available chapter'),
    );
    expect(state!.type, ReaderType.local);
    expect(state.chapter.id, 'saved');
    expect(state.chapters.map((item) => item.id), ['previous', 'saved']);
    expect(state.pageNo, 6);
  });

  test('never applies a saved page to the wrong chapter', () async {
    final result = await prepareHomeResume(
      saved,
      loadOfflineChapters: (_) async => [chapter('previous', 3)],
      loadNetworkChapters: (_) async => [chapter('other', 1)],
    );
    expect(result, isNull);
  });

  testWidgets('a deletion wins over a late history lookup', (tester) async {
    final changes = ChangeNotifier();
    addTearDown(changes.dispose);
    final first = Completer<HomeResumeCandidate?>();
    var loads = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ContinueReadingSection(
            changes: changes,
            load: () => ++loads == 1 ? first.future : Future.value(null),
          ),
        ),
      ),
    );
    changes.notifyListeners();
    await tester.pumpAndSettle();
    first.complete(saved);
    await tester.pumpAndSettle();
    expect(find.text('继续阅读'), findsNothing);
  });

  testWidgets(
    'at 2× text the accessible card reports true progress and opens once',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      final changes = ChangeNotifier();
      addTearDown(changes.dispose);
      final request = Completer<ComicState?>();
      var opens = 0;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: ContinueReadingSection(
                changes: changes,
                load: () async => saved,
                prepare: (_) {
                  opens++;
                  return request.future;
                },
              ),
            ),
          ),
          GoRoute(
            path: '/reader',
            builder: (_, route) {
              final state = route.extra! as ComicState;
              return Text('阅读器 ${state.chapter.id}/${state.pageNo}');
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.material(Brightness.dark),
          builder: (context, body) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: body!,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('第 4 话 · 第 7 页'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('继续阅读.*夜行图书馆.*第 7 页')),
        findsOneWidget,
      );
      await tester.tap(find.text('继续阅读'));
      await tester.tap(find.text('继续阅读'));
      await tester.pump();
      expect(opens, 1);
      final current = chapter('saved', 4);
      request.complete(
        ComicState(
          id: saved.comic.uid,
          title: saved.comic.title,
          chapters: [current],
          chapter: current,
          pageNo: 6,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('阅读器 saved/6'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
