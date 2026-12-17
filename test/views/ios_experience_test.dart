import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/database/read_record_helper.dart';
import 'package:cc_comic/network/models.dart' as net;
import 'package:cc_comic/providers/block_provider.dart';
import 'package:cc_comic/providers/search_provider.dart';
import 'package:cc_comic/providers/user_provider.dart';
import 'package:cc_comic/views/comic_details/collect_action.dart';
import 'package:cc_comic/views/mine/mine.dart' show FavoritePreview;
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/shared_preferences_util.dart';
import 'package:cc_comic/views/categories/categories.dart';
import 'package:cc_comic/views/comic_details/chapters_list.dart';
import 'package:cc_comic/views/comic_details/comic_actions.dart';
import 'package:cc_comic/views/comic_details/read_buttons.dart';
import 'package:cc_comic/views/home/navigation.dart';
import 'package:cc_comic/views/search/search_comics.dart';
import 'package:cc_comic/widgets/deferred_blur.dart';
import 'package:cc_comic/widgets/ios/transparency.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _Blocks extends Fake with ChangeNotifier implements BlockProvider {
  @override
  List<K> filterBlockedWords<K extends net.ComicBase>(List<K> list) => list;
}

Future<void> _pumpCompact(WidgetTester tester, Widget home) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 568);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.material(Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(2)),
        child: child!,
      ),
      home: home,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('accent colors preserve contrast on grouped surfaces and buttons', () {
    double contrast(Color a, Color b) {
      final ratio = (a.computeLuminance() + .05) / (b.computeLuminance() + .05);
      return ratio < 1 ? 1 / ratio : ratio;
    }

    for (final brightness in Brightness.values) {
      for (final accent in [
        AppTheme.tint,
        Colors.pink,
        Colors.yellow,
        Colors.black,
        Colors.white,
      ]) {
        final theme = AppTheme.material(brightness, accent: accent);
        final colors = theme.colorScheme;
        for (final background in [
          theme.scaffoldBackgroundColor,
          colors.surface,
          colors.onPrimary,
        ]) {
          expect(
            contrast(colors.primary, background),
            greaterThanOrEqualTo(4.5),
          );
        }
      }
    }
  });

  testWidgets(
    'large navigation title collapses with reachable toolbar controls',
    (tester) async {
      await _pumpCompact(
        tester,
        const Scaffold(
          body: CustomScrollView(
            slivers: [
              HomeHeader(title: '我的', showSettings: true),
              SliverToBoxAdapter(child: SizedBox(height: 1200)),
            ],
          ),
        ),
      );
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -250));
      await tester.pumpAndSettle();
      for (final label in ['搜索', '通知', '设置']) {
        final button = find.byTooltip(label);
        expect(button.hitTestable(), findsOneWidget);
        expect(tester.getSize(button).shortestSide, greaterThanOrEqualTo(44));
      }
    },
  );

  testWidgets('resume keeps the reading position and restart is in More', (
    tester,
  ) async {
    final calls = <(String?, int?)>[];
    await _pumpCompact(
      tester,
      Scaffold(
        appBar: AppBar(
          actions: [
            ComicMoreMenu(
              onCopyTitle: () {},
              onChooseFolder: () {},
              onRestart: () => calls.add((null, null)),
            ),
          ],
        ),
        body: Center(
          child: ComicReadButtons(
            readRecord: ComicReadRecord(
              cid: '1',
              chapterId: 'c4',
              pageNo: 6,
              chapterTitle: '第4话',
            ),
            onStartRead: ({chapterId, pageNo}) =>
                calls.add((chapterId, pageNo)),
          ),
        ),
      ),
    );
    await tester.tap(find.text('继续阅读'));
    expect(find.text('从头开始'), findsNothing);
    await tester.tap(find.byTooltip('更多操作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('从头开始'));
    await tester.pumpAndSettle();
    expect(calls, [('c4', 6), (null, null)]);
  });

  testWidgets('empty chapter list can be retried without starting the reader', (
    tester,
  ) async {
    var retries = 0;
    await _pumpCompact(
      tester,
      Scaffold(
        body: ChaptersList(
          chapters: const [],
          onRetry: () => retries++,
          startRead: ({chapterId, pageNo}) => fail('No chapter to open'),
        ),
      ),
    );
    expect(find.text('暂无可读章节'), findsOneWidget);
    await tester.tap(find.text('重新加载目录'));
    expect(retries, 1);
  });

  testWidgets('a transparency preference change removes the reader blur', (
    tester,
  ) async {
    Widget toolbar(bool enabled) => MaterialApp(
      home: ReduceTransparency(
        enabled: enabled,
        child: const DeferredBlur(active: true, child: Text('进度')),
      ),
    );
    await tester.pumpWidget(toolbar(false));
    expect(find.byType(BackdropFilter), findsOneWidget);
    await tester.pumpWidget(toolbar(true));
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('进度'), findsOneWidget);
  });

  testWidgets(
    'a confirmed favorite refreshes the profile once and ignores an older response',
    (tester) async {
      var changes = 0;
      final pending = Completer<net.ActionResponse>();
      final old = Completer<net.ComicsResponse>();
      var loads = 0;
      await _pumpCompact(
        tester,
        ChangeNotifierProvider(
          create: (_) => UserProvider(
            favorite: (id) {
              expect(id, 'c1');
              changes++;
              return pending.future;
            },
          ),
          child: Scaffold(
            body: ListView(
              children: [
                const CollectAction(id: 'c1', isFavorite: false),
                FavoritePreview(
                  fetch: (_) async {
                    if (++loads == 1) return old.future;
                    return net.ComicsResponse.empty;
                  },
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('收藏'));
      await tester.tap(find.text('收藏'));
      await tester.pump();
      expect(changes, 1);
      expect(loads, 1);
      pending.complete(net.ActionResponse(action: 'favourite'));
      await tester.pumpAndSettle();
      expect(loads, 2);
      old.complete(net.ComicsResponse.empty.copyWith.comics(total: 7));
      await tester.pumpAndSettle();
      expect(find.text('0'), findsOneWidget);
      expect(find.text('7'), findsNothing);
    },
  );

  test('a failed favorite does not invalidate the saved list', () async {
    final user = UserProvider(
      favorite: (_) async => throw StateError('offline'),
    );
    addTearDown(user.dispose);
    await expectLater(user.toggleFavorite('c1'), throwsStateError);
    expect(user.favoritesRevision, 0);
  });

  group('browse and search', () {
    setUp(() async {
      SharedPreferences.resetStatic();
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({});
      SharedPreferencesUtil.prefsWithCache =
          await SharedPreferencesWithCache.create(
            cacheOptions: const SharedPreferencesWithCacheOptions(),
          );
      AppConf().pagination = false;
      AppConf().blacklist = [];
      AppConf().visibleCategories = [];
    });

    testWidgets('category shortcuts survive a failed load and retry', (
      tester,
    ) async {
      var loads = 0;
      await _pumpCompact(
        tester,
        Scaffold(
          body: Categories(
            fetch: () async {
              if (++loads == 1) throw StateError('offline');
              return net.CategoriesResponse(categories: []);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('分类加载失败'), findsOneWidget);
      expect(find.text('最近更新'), findsOneWidget);
      await tester.ensureVisible(find.text('重新加载'));
      await tester.tap(find.text('重新加载'));
      await tester.pumpAndSettle();
      expect(loads, 2);
      expect(find.text('暂时没有分类'), findsOneWidget);
      expect(find.text('重新加载'), findsOneWidget);
      expect(find.text('选择分类'), findsNothing);
      expect(find.text('排行榜'), findsOneWidget);
    });

    testWidgets('hidden categories offer editing instead of a network retry', (
      tester,
    ) async {
      AppConf().visibleCategories = ['排行榜'];
      await _pumpCompact(
        tester,
        Scaffold(
          body: Categories(
            fetch: () async => net.CategoriesResponse(
              categories: [
                net.Category(
                  title: '全彩',
                  description: '',
                  thumb: net.ImageDetail(
                    fileServer: '',
                    path: 'cover.jpg',
                    originalName: 'cover.jpg',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('没有可显示的分类'), findsOneWidget);
      expect(find.text('选择分类'), findsOneWidget);
      expect(find.text('重新加载'), findsNothing);
      expect(find.text('排行榜'), findsOneWidget);
      expect(find.text('最近更新'), findsNothing);
    });

    Widget search(
      Future<net.SearchResponse> Function(net.SearchPayload) fetch,
    ) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<BlockProvider>(create: (_) => _Blocks()),
          ChangeNotifierProvider(create: (_) => SearchProvider()),
        ],
        child: SearchComics(keyword: '旧', fetch: fetch),
      );
    }

    testWidgets('retrying a failed next page does not skip any pages', (
      tester,
    ) async {
      final calls = <int>[];
      await _pumpCompact(
        tester,
        search((request) async {
          calls.add(request.page);
          if (calls.length == 2) throw StateError('offline');
          return net.SearchResponse(
            comics: net.SearchComics(
              docs: const [],
              total: 2,
              page: request.page,
              pages: 2,
              limit: 1,
            ),
          );
        }),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('加载更多'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('加载失败，点按重试'));
      await tester.pumpAndSettle();
      expect(calls, [1, 2, 2]);
      expect(find.text('没有更多数据了'), findsOneWidget);
    });

    testWidgets('applying a filter submits the edited search from page one', (
      tester,
    ) async {
      final requests = <net.SearchPayload>[];
      await _pumpCompact(
        tester,
        search((request) async {
          requests.add(request);
          return net.SearchResponse.empty;
        }),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), '  新书  ');
      await tester.tap(find.byTooltip('筛选'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('旧到新'));
      await tester.pump();
      await tester.tap(find.text('应用'));
      await tester.pumpAndSettle();
      expect(requests.length, 2);
      expect(requests.last.keyword, '新书');
      expect(requests.last.page, 1);
      expect(requests.last.sort, net.ComicSortType.da);
      expect(find.text('没有找到“新书”'), findsOneWidget);
    });

    testWidgets('a late response cannot replace a newer search', (
      tester,
    ) async {
      final pending = <String, Completer<net.SearchResponse>>{};
      await _pumpCompact(
        tester,
        search((payload) {
          expect(payload.page, 1);
          return (pending[payload.keyword] = Completer<net.SearchResponse>())
              .future;
        }),
      );
      await tester.enterText(find.byType(EditableText), '  新  ');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      pending['新']!.complete(net.SearchResponse.empty);
      await tester.pumpAndSettle();
      expect(find.text('没有找到“新”'), findsOneWidget);
      pending['旧']!.completeError(StateError('stale'));
      await tester.pumpAndSettle();
      expect(find.text('没有找到“新”'), findsOneWidget);
      expect(find.textContaining('搜索失败'), findsNothing);
    });

    testWidgets('cancelling the filter does not change the search', (
      tester,
    ) async {
      final requests = <net.SearchPayload>[];
      await _pumpCompact(
        tester,
        search((payload) async {
          requests.add(payload);
          return net.SearchResponse.empty;
        }),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('筛选'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('全彩'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('全彩'));
      await tester.pump();
      expect(find.text('已选 1 个分类'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(requests, hasLength(1));
      expect(requests.single.categories, isEmpty);
    });
  });
}
