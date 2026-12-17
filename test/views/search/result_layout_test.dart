import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/database/history_helper.dart';
import 'package:cc_comic/views/comics/comics_list_item.dart';
import 'package:cc_comic/views/comics/comics_paging.dart';
import 'package:cc_comic/widgets/ui_image.dart';
import 'package:cc_comic/views/mine/favorites.dart';
import 'package:cc_comic/views/mine/history.dart';
import 'package:cc_comic/providers/block_provider.dart';
import 'package:cc_comic/network/models.dart' as net;
import 'package:cc_comic/views/comics/comics.dart';
import 'package:cc_comic/views/search/search_comics.dart';
import 'package:provider/provider.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/shared_preferences_util.dart';
import 'package:cc_comic/views/comics/comics_page.dart';
import 'package:cc_comic/views/comics/tmi_list.dart';
import 'package:cc_comic/views/settings/browse_mode.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _Blocks extends Fake with ChangeNotifier implements BlockProvider {
  @override
  List<K> filterBlockedWords<K extends net.ComicBase>(List<K> list) => list;
}

Future<void> _compact(
  WidgetTester tester,
  Widget body, {
  double width = 320,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 568);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.material(Brightness.dark),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(2)),
        child: child!,
      ),
      home: ChangeNotifierProvider<BlockProvider>(
        create: (_) => _Blocks(),
        child: Scaffold(body: body),
      ),
    ),
  );
}

net.Doc _book(String id, String title, {bool finished = false}) => net.Doc(
  uid: id,
  title: title,
  author: '作者 ${id.toUpperCase()}',
  categories: const ['奇幻冒险', '长篇'],
  epsCount: 3,
  finished: finished,
  likesCount: 48,
  totalViews: 120,
  pagesCount: 83,
  thumb: net.ImageDetail(
    fileServer: 'https://example.invalid/static',
    path: '$id.jpg',
    originalName: '$id.jpg',
  ),
  tags: const [],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    SharedPreferencesUtil.prefsWithCache =
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(),
        );
    AppConf()
      ..comicBlockMode = ComicBlockMode.simple
      ..scale = 1
      ..pagination = false;
  });

  testWidgets('compact grid reserves cover, gap and two Dynamic Type lines', (
    tester,
  ) async {
    await _compact(
      tester,
      TMIList(
        itemCount: 10,
        itemBuilder: (context, index) => Column(
          key: ValueKey(index),
          children: [
            const AspectRatio(aspectRatio: 1 / 1.4),
            const SizedBox(height: 6),
            Text(
              '卷 $index\n第二行',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.subhead,
            ),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final size = tester.getSize(find.byKey(const ValueKey(0)));
    expect(
      size.height,
      greaterThanOrEqualTo(size.width * 1.4 + 6 + 2 * 28 * 1.4),
    );
    expect(
      tester
          .widget<CustomScrollView>(find.byType(CustomScrollView))
          .keyboardDismissBehavior,
      ScrollViewKeyboardDismissBehavior.onDrag,
    );
  });

  for (final mode in ComicBlockMode.values) {
    testWidgets('filtered ${mode.name} page still has a next-page action', (
      tester,
    ) async {
      AppConf().comicBlockMode = mode;
      int loads = 0;
      await _compact(
        tester,
        ComicsPage(
          comics: const [],
          loading: false,
          currentPage: 1,
          pages: 3,
          pagination: false,
          onPageChange: (_) {},
          onLoadMore: () => loads++,
        ),
      );
      expect(find.text('暂无内容'), findsOneWidget);
      await tester.tap(find.text('加载更多').hitTestable());
      expect(loads, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'category append failure keeps the previous page and retries the same index',
    (tester) async {
      final pages = <int>[];
      await _compact(
        tester,
        Comics(
          c: '测试',
          fetch: (payload) async {
            pages.add(payload.page!);
            if (pages.length == 2) throw StateError('offline');
            return net.ComicsResponse.empty.copyWith.comics(
              page: payload.page!,
              pages: 2,
              total: 2,
            );
          },
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('加载更多'));
      await tester.pumpAndSettle();
      expect(find.text('暂无内容'), findsOneWidget);
      await tester.tap(find.text('加载失败，点按重试'));
      await tester.pumpAndSettle();
      expect(pages, [1, 2, 2]);
      expect(find.text('没有更多数据了'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'search shows a single accessible page control and active filters',
    (tester) async {
      AppConf().pagination = true;
      await _compact(
        tester,
        SearchComics(
          keyword: '测试',
          categories: const {'故事'},
          fetch: (_) async => net.SearchResponse.empty.copyWith.comics(
            page: 1,
            pages: 3,
            total: 12,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 / 3'), findsOneWidget);
      expect(find.textContaining('共 12 部'), findsOneWidget);
      expect(find.textContaining('故事'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'category details show its real title, status and compact paging',
    (tester) async {
      AppConf()
        ..pagination = true
        ..comicBlockMode = ComicBlockMode.detailed;
      final requests = <int>[];
      final sorts = <net.ComicSortType?>[];
      await _compact(
        tester,
        Comics(
          c: '奇幻冒险',
          navigationTitle: '分类',
          fetch: (payload) async {
            requests.add(payload.page!);
            sorts.add(payload.s);
            return net.ComicsResponse.empty.copyWith.comics(
              page: payload.page!,
              pages: 231,
              total: 5775,
              docs: [_book('a', '翻过海岸线', finished: true), _book('b', '等风来')],
            );
          },
        ),
        width: 402,
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('分类'), findsNothing);
      expect(find.text('奇幻冒险'), findsOneWidget);
      expect(find.text('共 5,775 部漫画'), findsOneWidget);
      expect(find.text('排序：新到旧'), findsNothing);
      expect(find.byTooltip('排序'), findsOneWidget);
      final row = find.byType(ComicsListItem).first;
      final rowBounds = tester.getRect(row);
      final pagerBounds = tester.getRect(find.byType(ComicsPagingBar));
      expect(pagerBounds.left, closeTo(rowBounds.left, 0.01));
      expect(pagerBounds.right, closeTo(rowBounds.right, 0.01));
      final cover = find.descendant(of: row, matching: find.byType(UiImage));
      expect(tester.getSize(cover).width, 64);
      expect(find.text('1 / 231'), findsOneWidget);
      expect(find.text('翻过海岸线'), findsOneWidget);
      expect(find.text('作者 A'), findsOneWidget);
      expect(find.text('完结 · 83 页 · 48 喜欢'), findsOneWidget);
      final title = tester.widget<Text>(find.text('翻过海岸线'));
      final author = tester.widget<Text>(find.text('作者 A'));
      expect(title.style!.fontSize!, greaterThan(author.style!.fontSize!));
      expect(tester.takeException(), isNull);
      await tester.tap(find.bySemanticsLabel('下一页').hitTestable());
      await tester.pump();
      await tester.pump();
      expect(requests, [1, 2]);
      expect(find.text('2 / 231'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('上一页').hitTestable());
      await tester.pumpAndSettle();
      expect(requests, [1, 2, 1]);
      await tester.tap(find.byTooltip('排序'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('旧到新').hitTestable());
      await tester.pumpAndSettle();
      expect(requests, [1, 2, 1, 1]);
      expect(sorts.last, net.ComicSortType.da);
      expect(find.text('排序：旧到新'), findsNothing);
    },
  );

  testWidgets('history uses the same inset shelf, with local append retry', (
    tester,
  ) async {
    AppConf().comicBlockMode = ComicBlockMode.detailed;
    final requests = <int>[];
    final doc = _book('hist', '读到海边');
    final history = net.HistoryDoc(
      id: null,
      title: doc.title,
      author: doc.author,
      totalViews: doc.totalViews,
      totalLikes: doc.totalLikes,
      pagesCount: doc.pagesCount,
      epsCount: doc.epsCount,
      finished: doc.finished,
      categories: doc.categories,
      thumb: doc.thumb,
      likesCount: doc.likesCount,
      uid: doc.uid,
      tags: doc.tags,
      updatedAt: '2026-12-15',
      createdAt: '2026-12-14',
    );
    await _compact(
      tester,
      History(
        queryPage: (page) async {
          requests.add(page);
          if (requests.length == 2) throw StateError('local failure');
          return HistoryPageResult(
            comics: page == 1 ? [history] : [],
            hasMore: page == 1,
            page: page,
          );
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('最近浏览'), findsOneWidget);
    expect(find.byType(ComicsListItem), findsOneWidget);
    expect(find.text('读到海边'), findsOneWidget);
    expect(tester.getTopLeft(find.byType(ComicsListItem)).dx, 20);
    expect(find.text('1 / 1'), findsNothing);
    await tester.ensureVisible(find.text('加载更多'));
    await tester.tap(find.text('加载更多'));
    await tester.pumpAndSettle();
    expect(find.text('读到海边'), findsOneWidget);
    await tester.tap(find.text('加载失败，点按重试'));
    await tester.pumpAndSettle();
    expect(requests, [1, 2, 2]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'favorites use the shared book row and retain long-press selection',
    (tester) async {
      AppConf()
        ..comicBlockMode = ComicBlockMode.detailed
        ..pagination = true;
      await _compact(
        tester,
        Favorites(
          fetch: (_) async => net.ComicsResponse.empty.copyWith.comics(
            total: 231,
            page: 1,
            pages: 12,
            docs: [_book('fav', '藏在书架')],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('收藏漫画'), findsOneWidget);
      expect(find.text('共 231 部漫画'), findsOneWidget);
      expect(find.text('1 / 12'), findsOneWidget);
      expect(tester.getTopLeft(find.byType(ComicsListItem)).dx, 20);
      await tester.longPress(find.byType(ComicsListItem));
      await tester.pumpAndSettle();
      expect(find.text('已选 1 项'), findsOneWidget);
      expect(find.text('批量下载(1)'), findsOneWidget);
      await tester.tap(find.byTooltip('退出选择'));
      await tester.pumpAndSettle();
      expect(find.text('收藏漫画'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'last compact row stays above the home indicator and opens its comic',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(402, 620);
      tester.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.reset);
      AppConf().comicBlockMode = ComicBlockMode.detailed;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => ChangeNotifierProvider<BlockProvider>(
              create: (_) => _Blocks(),
              child: Comics(
                c: '奇幻冒险',
                fetch: (_) async => net.ComicsResponse.empty.copyWith.comics(
                  total: 9,
                  page: 1,
                  pages: 1,
                  docs: List.generate(9, (i) => _book('book-$i', '书目 $i')),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/details/:id',
            builder: (_, state) =>
                Scaffold(body: Text('详情：${state.pathParameters['id']}')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.material(Brightness.light),
        ),
      );
      await tester.pumpAndSettle();
      final last = find.text('书目 8');
      await tester.scrollUntilVisible(
        last,
        300,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();
      expect(tester.getBottomRight(last).dy, lessThan(620 - 34));
      await tester.tap(last);
      await tester.pumpAndSettle();
      expect(find.text('详情：book-8'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
