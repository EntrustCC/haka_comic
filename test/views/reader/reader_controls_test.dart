import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/database/read_record_helper.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/shared_preferences_util.dart';
import 'package:haka_comic/views/reader/providers/list_state_provider.dart';
import 'package:haka_comic/views/reader/providers/reader_provider.dart';
import 'package:haka_comic/views/reader/reader.dart';
import 'package:haka_comic/views/reader/state/comic_state.dart';
import 'package:haka_comic/views/reader/state/read_mode.dart';
import 'package:haka_comic/views/reader/widgets/app_bar.dart';
import 'package:haka_comic/views/reader/widgets/bottom.dart';
import 'package:haka_comic/views/reader/widgets/reader_sheets.dart';
import 'package:haka_comic/views/reader/widgets/vertical_list/gesture.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final chapters = List.generate(
    25,
    (i) => Chapter(
      uid: 'uid$i',
      id: 'id$i',
      title: '第${i + 1}章',
      order: i + 1,
      updated_at: '',
    ),
  );
  final images = List.generate(
    11,
    (i) => LocalImage(uid: 'u$i', id: 'p$i', url: 'p$i.jpg'),
  );
  final records = <ComicReadRecord>[];
  setUp(() async {
    records.clear();
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    SharedPreferencesUtil.prefsWithCache =
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(),
        );
    AppConf().readMode = ReadMode.leftToRight;
    AppConf().menuLocked = false;
  });

  Future<ReaderProvider> pumpBar(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
    ReadMode mode = ReadMode.leftToRight,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    AppConf().readMode = mode;
    final reader = ReaderProvider(
      state: ComicState(
        id: 'id',
        title: '一本很长很长的漫画名字',
        chapters: chapters,
        chapter: chapters[10],
        pageNo: 0,
      ),
      fetchImages: (_) => Completer<List<ImageBase>>().future,
      saveReadRecord: (record) async {
        records.add(record);
      },
    )..handler.mutate(mode.isVertical ? [images.first] : images);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: reader),
          ChangeNotifierProvider(create: (_) => ListStateProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.material(Brightness.light),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: Stack(
              children: [
                if (mode.isVertical)
                  GestureWrapper(
                    openOrCloseToolbar: reader.openOrCloseToolbar,
                    jumpOffset: reader.pageTurnForVertical,
                    child: ScrollablePositionedList.builder(
                      itemCount: 1,
                      itemScrollController: reader.itemScrollController,
                      scrollOffsetController: reader.scrollOffsetController,
                      itemBuilder: (_, index) => const SizedBox(
                        height: 3200,
                        child: ColoredBox(color: Colors.grey),
                      ),
                    ),
                  )
                else
                  PageView.builder(
                    controller: reader.pageController,
                    itemCount: reader.pageCount,
                    itemBuilder: (context, index) =>
                        Center(child: Text('page $index')),
                  ),
                const ReaderAppBar(),
                const ReaderBottom(),
              ],
            ),
          ),
        ),
      ),
    );
    reader.initPreloadController(tester.element(find.byType(ReaderBottom)));
    reader.openOrCloseToolbar();
    await tester.pumpAndSettle();
    return reader;
  }

  testWidgets(
    'scrub previews page numbers without changing the page until release',
    (tester) async {
      final reader = await pumpBar(tester);
      final track = tester.getRect(find.byType(Slider));
      final touch = await tester.startGesture(
        Offset(track.left + 24, track.center.dy),
      );
      await touch.moveTo(track.center);
      await tester.pump();
      expect(reader.pageNo, 0);
      expect(find.text('6 / 11'), findsOneWidget);
      expect(records, isEmpty);
      await touch.up();
      await tester.pumpAndSettle();
      expect(reader.pageNo, 5);
      expect(reader.pageController.page, 5);
      expect(records.single.pageNo, 5);
    },
  );

  testWidgets(
    'double-page jumps save original page indices, including an odd final page',
    (tester) async {
      final reader = await pumpBar(tester, mode: ReadMode.doubleRightToLeft);
      expect(find.text('1–2 / 11'), findsOneWidget);
      await tester.tap(find.text('1–2 / 11'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), '12');
      await tester.pump();
      expect(find.textContaining('请输入 1 到 11'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), '11');
      await tester.pump();
      await tester.tap(find.text('跳转'));
      await tester.pumpAndSettle();
      expect(reader.pageNo, 5);
      expect(reader.pageController.page, 5);
      expect(records.single.pageNo, 10);
      expect(reader.showToolbar, isFalse);
    },
  );

  testWidgets(
    'directory search and selection keep the old progress in its own chapter',
    (tester) async {
      final reader = await pumpBar(tester);
      await tester.tap(find.text('目录'));
      await tester.pumpAndSettle();
      expect(find.byType(ChapterSheet), findsOneWidget);
      expect(find.text('第11章').hitTestable(), findsOneWidget);
      await tester.enterText(find.byType(EditableText), '第22章');
      await tester.pumpAndSettle();
      reader.onPageNoChanged(6);
      await tester.tap(find.widgetWithText(InkWell, '第22章'));
      await tester.pumpAndSettle();
      expect(reader.chapter, chapters[21]);
      expect(reader.pageNo, 0);
      expect(records.single.chapterId, chapters[10].id);
      expect(records.single.pageNo, 6);
    },
  );

  testWidgets('a tap dismisses controls before scrolling a single tall image', (
    tester,
  ) async {
    final reader = await pumpBar(tester, mode: ReadMode.vertical);
    final position = reader.scrollOffsetController.position;
    const lowerTap = Offset(190, 620);
    await tester.tapAt(lowerTap);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(reader.showToolbar, isFalse);
    expect(position.extentBefore, 0);

    await tester.tapAt(lowerTap);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(reader.chapter, chapters[10]);
    expect(position.extentBefore, greaterThan(0));
    reader.pageTurnForVertical(-100);
    await tester.pumpAndSettle();
    expect(reader.chapter, chapters[10]);

    reader.pageTurnForVertical(5000);
    await tester.pumpAndSettle();
    expect(position.extentAfter, closeTo(0, .5));
    expect(reader.chapter, chapters[10]);
    reader.pageTurnForVertical(100);
    await tester.pumpAndSettle();
    expect(reader.chapter, chapters[11]);
  });

  testWidgets(
    'smooth scrolling tracks elapsed time and pauses without skipping a tall image',
    (tester) async {
      final reader = await pumpBar(tester, mode: ReadMode.vertical);
      reader.hideToolbar();
      await tester.pumpAndSettle();
      final position = reader.scrollOffsetController.position;
      reader.startSmoothScroll(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final first = position.extentBefore;
      expect(first, greaterThan(0));
      await tester.pump(const Duration(milliseconds: 8));
      await tester.pump(const Duration(milliseconds: 8));
      expect(position.extentBefore, closeTo(first * 2, .01));
      reader.openOrCloseToolbar();
      await tester.pumpAndSettle();
      final paused = position.extentBefore;
      await tester.pump(const Duration(seconds: 1));
      expect(position.extentBefore, paused);
      expect(reader.chapter, chapters[10]);
      reader.stopPageTurn();
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'backgrounding flushes progress and respects toolbar pause on resume',
    (tester) async {
      AppConf().enableVolume = false;
      final reader = ReaderProvider(
        state: ComicState(
          id: 'id',
          title: '漫画',
          chapters: chapters,
          chapter: chapters.first,
          pageNo: 0,
        ),
        fetchImages: (_) => Completer<List<ImageBase>>().future,
        saveReadRecord: (record) async {
          records.add(record);
        },
      );
      final binding = tester.binding;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: reader),
            ChangeNotifierProvider(create: (_) => ListStateProvider()),
          ],
          child: const MaterialApp(home: Reader()),
        ),
      );
      addTearDown(() {
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        AppConf().enableVolume = true;
      });
      reader.startPageTurn();
      final timer = reader.turnPageTimer!;
      reader.onPageNoChanged(7);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      expect(records.single.pageNo, 7);
      expect(timer.isActive, isFalse);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(reader.turnPageTimer?.isActive, isTrue);
      reader.openOrCloseToolbar();
      await tester.pump();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(reader.turnPageTimer, isNull);
      reader.hideToolbar();
      await tester.pump();
      expect(reader.turnPageTimer?.isActive, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      reader.dispose();
      expect(records, hasLength(1));
    },
  );

  testWidgets(
    'smooth resume never replays background time or starts two clocks',
    (tester) async {
      final reader = await pumpBar(tester, mode: ReadMode.vertical);
      reader.hideToolbar();
      await tester.pumpAndSettle();
      reader.startPageTurn();
      final oldTimer = reader.turnPageTimer!;
      reader.startSmoothScroll(tester);
      expect(oldTimer.isActive, isFalse);
      final scroll = reader.scrollOffsetController.position;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final before = scroll.extentBefore;
      expect(before, greaterThan(0));
      reader.setAppActive(false);
      await tester.pump(const Duration(seconds: 20));
      expect(scroll.extentBefore, before);
      reader.setAppActive(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(scroll.extentBefore, closeTo(2 * before, .01));
      reader.stopPageTurn();
      await tester.pumpWidget(const SizedBox.shrink());
      reader.dispose();
    },
  );

  testWidgets('leaving immediately flushes the last page once', (tester) async {
    final reader = await pumpBar(tester);
    reader.onPageNoChanged(6);
    reader.onPageNoChanged(7);
    expect(records, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    reader.dispose();
    expect(records.single.pageNo, 7);
    await tester.pump(const Duration(milliseconds: 100));
    expect(records.single.chapterId, chapters[10].id);
  });

  testWidgets('the mode selector retains the same content offset', (
    tester,
  ) async {
    final reader = await pumpBar(tester);
    reader.onSliderChanged(4);
    await tester.pumpAndSettle();
    await tester.tap(find.text('模式'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('双页从右到左'));
    await tester.pumpAndSettle();
    expect(reader.readMode, ReadMode.doubleRightToLeft);
    expect(reader.pageNo, 2);
    expect(reader.showToolbar, isFalse);
    expect(AppConf().readMode, ReadMode.doubleRightToLeft);
  });

  testWidgets(
    'automatic reading pauses on opening controls and can be stopped',
    (tester) async {
      final reader = await pumpBar(tester);
      await tester.tap(find.text('自动'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('定时翻页'));
      await tester.pumpAndSettle();
      expect(reader.isPageTurning, isTrue);
      expect(reader.showToolbar, isFalse);
      reader.openOrCloseToolbar();
      await tester.pumpAndSettle();
      expect(reader.turnPageTimer, isNull);
      await tester.tap(find.text('结束'));
      await tester.pumpAndSettle();
      expect(reader.isPageTurning, isFalse);
      expect(find.text('目录').hitTestable(), findsOneWidget);
    },
  );

  for (final size in [const Size(320, 568), const Size(844, 390)]) {
    testWidgets('all reader actions remain reachable at 2x text on $size', (
      tester,
    ) async {
      await pumpBar(tester, size: size, textScale: 2);
      for (final label in ['目录', '模式', '自动', '设置']) {
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      await tester.tap(find.text('设置'));
      await tester.pumpAndSettle();
      expect(find.text('阅读设置'), findsOneWidget);
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();
      expect(find.text('设置').hitTestable(), findsOneWidget);
    });
  }
}
