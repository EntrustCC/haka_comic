import 'dart:async';

import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/network/models.dart' as model;
import 'package:cc_comic/providers/block_provider.dart';
import 'package:cc_comic/utils/shared_preferences_util.dart';
import 'package:cc_comic/views/comics/comics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _Blocks extends Fake with ChangeNotifier implements BlockProvider {
  @override
  List<T> filterBlockedWords<T extends model.ComicBase>(List<T> list) =>
      list.where((d) => d.uid != 'hidden').toList();
}

model.Doc _book(String id) => model.Doc(
  uid: id,
  author: '小北',
  categories: [],
  epsCount: 1,
  finished: true,
  likesCount: 7,
  pagesCount: 34,
  thumb: model.ImageDetail(
    fileServer: 'https://example.invalid',
    path: '',
    originalName: '',
  ),
  title: id,
  totalViews: 99,
  tags: [],
);

model.ComicsResponse _result(int page, List<String> ids) =>
    model.ComicsResponse(
      comics: model.Comics(
        docs: ids.map(_book).toList(),
        limit: 20,
        page: page,
        pages: 231,
        total: 4611,
      ),
    );

void main() {
  late Map<String, Object?> state;
  late Future<Object?> Function(String, Object?) perform;
  Widget capture(
    Map<String, Object?> snapshot,
    Future<Object?> Function(String, Object?) callback,
  ) {
    state = snapshot;
    perform = callback;
    return const SizedBox.expand();
  }

  Widget blocks(Widget child) => ChangeNotifierProvider<BlockProvider>(
    create: (_) => _Blocks(),
    child: child,
  );
  List<String> ids() =>
      (state['rows'] as List).map((row) => row['id'] as String).toList();

  Map<String, Object?> ticket() => {
    'page': state['page'],
    'token': state['token'],
  };

  setUp(() async {
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    SharedPreferencesUtil.prefsWithCache =
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(),
        );
    AppConf().pagination = true;
  });

  testWidgets(
    'category keeps filtered paging, bounded direct jump, exact retry and sort',
    (tester) async {
      final calls = <model.ComicsPayload>[];
      bool fail = true;
      await tester.pumpWidget(
        blocks(
          MaterialApp(
            home: Comics(
              c: '禁书目录',
              t: '长篇',
              a: '作者',
              ca: '用户',
              ct: '翻译组',
              nativeBuilder: capture,
              fetch: (payload) async {
                calls.add(payload);
                if (payload.page == 231 && fail) {
                  fail = false;
                  throw StateError('internal failure');
                }
                return _result(payload.page!, ['p${payload.page}', 'hidden']);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(state['title'], '禁书目录');
      expect(state['total'], 4611);
      expect(state['page'], 1);
      expect(state['pages'], 231);
      expect(ids(), ['p1']);
      await perform('page', 0);
      await perform('page', 232);
      expect(state['grid'], true);
      expect(calls.length, 1);
      final anchor = state['scrollRevision'];
      await perform('page', 230);
      await tester.pumpAndSettle();
      expect(state['scrollRevision'], isNot(anchor));
      final jumped = state['scrollRevision'];
      expect(ids(), ['p230']);
      await perform('loadMore', ticket());
      await tester.pumpAndSettle();
      expect(state['page'], 230);
      expect(ids(), ['p230']);
      expect(state['failedPage'], 231);
      expect(state.toString(), isNot(contains('internal failure')));
      await perform('retry', null);
      await tester.pumpAndSettle();
      expect(state['page'], 231);
      expect(ids(), ['p230', 'p231']);
      expect(state['scrollRevision'], jumped);
      await perform('loadMore', ticket());
      expect(state['failedPage'], isNull);
      await perform('sort', 'ld');
      await tester.pumpAndSettle();
      expect(state['page'], 1);
      expect(state['sort'], 'ld');
      expect(calls.map((p) => p.page), [1, 230, 231, 231, 1]);
      expect(calls.last.toJson(), {
        'page': 1,
        's': 'ld',
        'c': '禁书目录',
        't': '长篇',
        'a': '作者',
        'ca': '用户',
        'ct': '翻译组',
      });
    },
  );

  testWidgets(
    'infinite pages append without duplicate rows, keep open action scoped to visible IDs',
    (tester) async {
      AppConf().pagination = false;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Comics(
              t: '数据',
              nativeBuilder: capture,
              fetch: (payload) async => _result(payload.page!, [
                'existing',
                if (payload.page == 2) 'new/id',
                'hidden',
              ]),
            ),
          ),
          GoRoute(
            path: '/details/:id',
            builder: (_, state) => Text('详情 ${state.pathParameters['id']}'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(blocks(MaterialApp.router(routerConfig: router)));
      await tester.pumpAndSettle();
      final firstTicket = ticket();
      await perform('loadMore', firstTicket);
      await tester.pumpAndSettle();
      final scrollAnchor = state['scrollRevision'];
      expect(state['page'], 2);
      expect(ids(), ['existing', 'new/id']);
      await perform('loadMore', firstTicket);
      await perform('open', 'hidden');
      expect(router.canPop(), false);
      await perform('open', 'new/id');
      await tester.pumpAndSettle();
      expect(find.text('详情 new/id'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(ids(), ['existing', 'new/id']);
      expect(state['page'], 2);
      expect(state['scrollRevision'], scrollAnchor);
    },
  );
  testWidgets(
    'repeat or hidden pages pause automatic loading but allow manual continuation',
    (tester) async {
      final calls = <int>[];
      await tester.pumpWidget(
        blocks(
          MaterialApp(
            home: Comics(
              nativeBuilder: capture,
              fetch: (p) async {
                calls.add(p.page!);
                return _result(p.page!, [
                  'same',
                  'hidden',
                  if (p.page == 3) 'next',
                ]);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(state['canPrefetch'], true);
      await perform('prefetch', ticket());
      await tester.pumpAndSettle();
      expect(state['canPrefetch'], false);
      await perform('prefetch', ticket());
      expect(calls, [1, 2]);
      await perform('loadMore', ticket());
      await tester.pumpAndSettle();
      expect(ids(), ['same', 'next']);
      expect(state['canPrefetch'], true);
    },
  );

  testWidgets(
    'jump and sort discard outdated requests; changing category also invalidates',
    (tester) async {
      final append = Completer<model.ComicsResponse>();
      final jump = Completer<model.ComicsResponse>();
      final sort = Completer<model.ComicsResponse>();
      Future<model.ComicsResponse> fetch(model.ComicsPayload p) async {
        if (p.c == '新分类') return _result(1, ['current-category']);
        if (p.page == 2) return append.future;
        if (p.page == 230) return jump.future;
        if (p.s == model.ComicSortType.ld) return sort.future;
        return _result(1, ['start']);
      }

      Future<void> show(String category) => tester.pumpWidget(
        blocks(
          MaterialApp(
            home: Comics(c: category, fetch: fetch, nativeBuilder: capture),
          ),
        ),
      );
      await show('旧分类');
      await tester.pumpAndSettle();
      final requested = perform('loadMore', ticket());
      final second = perform('page', 230);
      final third = perform('sort', 'ld');
      await show('新分类');
      await tester.pumpAndSettle();

      sort.complete(_result(1, ['outdated-sort']));
      jump.complete(_result(230, ['outdated-jump']));
      append.complete(_result(2, ['outdated-append']));
      await Future.wait([requested, second, third]);
      await tester.pumpAndSettle();
      expect(state['title'], '新分类');
      expect(state['page'], 1);
      expect(ids(), ['current-category']);
    },
  );

  testWidgets(
    'stored detail mode takes priority over grid default; choosing grid keeps rows',
    (tester) async {
      await SharedPreferencesUtil.prefsWithCache.setString(
        'comicBlockMode',
        '详细',
      );
      await tester.pumpWidget(
        blocks(
          MaterialApp(
            home: Comics(
              nativeBuilder: capture,
              fetch: (_) async => _result(1, ['a']),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(state['grid'], false);
      await perform('display', 'grid');
      await tester.pumpAndSettle();
      expect(state['grid'], true);
      expect(ids(), ['a']);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        blocks(
          MaterialApp(
            home: Comics(
              nativeBuilder: capture,
              fetch: (_) async => _result(1, ['b']),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(state['grid'], true);
    },
  );
}
