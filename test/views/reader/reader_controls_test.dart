import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSlider;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/database/read_record_helper.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/shared_preferences_util.dart';
import 'package:cc_comic/views/reader/providers/list_state_provider.dart';
import 'package:cc_comic/views/reader/providers/reader_provider.dart';
import 'package:cc_comic/views/reader/reader.dart';
import 'package:cc_comic/views/reader/state/comic_state.dart';
import 'package:cc_comic/views/reader/state/read_mode.dart';
import 'package:cc_comic/views/reader/widgets/app_bar.dart';
import 'package:cc_comic/views/reader/widgets/bottom.dart';
import 'package:cc_comic/views/reader/widgets/reader_settings.dart';
import 'package:cc_comic/views/reader/widgets/reader_sheets.dart';
import 'package:cc_comic/views/reader/widgets/reader_keyboard_listener.dart';
import 'package:cc_comic/views/reader/widgets/vertical_list/gesture.dart';
import 'package:cc_comic/widgets/deferred_blur.dart';
import 'package:cc_comic/widgets/ios/ios_slider.dart';
import 'package:cc_comic/widgets/ios/transparency.dart';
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
    bool reduceTransparency = false,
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
            child: ReduceTransparency(
              enabled: reduceTransparency,
              child: child!,
            ),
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
    'iOS reader floats above safe areas without glass in opaque mode',
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      final reader = await pumpBar(
        tester,
        textScale: 2,
        reduceTransparency: true,
      );
      final bars = find.byType(DeferredBlur);
      expect(bars, findsNWidgets(2));
      final top = tester.getRect(bars.first);
      final bottom = tester.getRect(bars.last);
      expect(top.top, greaterThanOrEqualTo(47));
      expect(bottom.bottom, lessThanOrEqualTo(844 - 34));
      for (final rect in [top, bottom]) {
        expect(rect.left, greaterThan(0));
        expect(rect.center.dx, closeTo(195, 0.1));
      }
      expect(find.byType(UiKitView), findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('目录').hitTestable(), findsOneWidget);
      expect(find.byTooltip('锁定菜单').hitTestable(), findsOneWidget);
      reader.hideToolbar();
      await tester.pumpAndSettle();
      expect(find.text('目录').hitTestable(), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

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

  testWidgets(
    'iOS directory routes by original native index and preserves reading position on dismiss',
    (tester) async {
      const channel = MethodChannel('cc_comic/reader_chapters');
      final messenger = tester.binding.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      var pending = Completer<int?>();
      messenger.setMockMethodCallHandler(channel, (call) {
        calls.add(call);
        return pending.future;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final reader = await pumpBar(tester, reduceTransparency: true);
      bool nativeLayersSuspended() => tester
          .widgetList<DeferredBlur>(find.byType(DeferredBlur))
          .any((widget) => widget.suppressPlatformView);
      reader.onPageNoChanged(6);
      await tester.pump();

      Future<void> open() async {
        await tester.tap(find.text('目录'));
        await tester.pumpAndSettle();
        expect(nativeLayersSuspended(), isTrue);
        expect(find.byType(ChapterSheet), findsNothing);
      }

      await open();
      expect(calls.single.method, 'present');
      final args = calls.single.arguments as Map;
      expect(args['currentIndex'], 10);
      expect(args['newestFirst'], isFalse);
      final entries = args['entries'] as List;
      expect(entries.length, chapters.length);
      expect(entries[21], {'index': 21, 'title': '第22章', 'order': 22});
      pending.complete(null);
      await tester.pumpAndSettle();
      expect(nativeLayersSuspended(), isFalse);
      expect(reader.chapter, chapters[10]);
      expect(reader.pageNo, 6);

      pending = Completer<int?>();
      await open();
      pending.complete(99);
      await tester.pumpAndSettle();
      expect(nativeLayersSuspended(), isFalse);
      expect(reader.chapter, chapters[10]);
      expect(reader.pageNo, 6);

      pending = Completer<int?>();
      await open();
      pending.complete(21);
      await tester.pumpAndSettle();
      expect(nativeLayersSuspended(), isFalse);
      expect(reader.chapter, chapters[21]);
      expect(reader.pageNo, 0);
      expect(records.single.chapterId, chapters[10].id);
      expect(records.single.pageNo, 6);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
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
    'reader viewport does not collapse when the page badge is hidden',
    (tester) async {
      final view = tester.view;
      view.devicePixelRatio = 1;
      view.physicalSize = const Size(402, 874);
      addTearDown(view.reset);
      AppConf().enableVolume = false;
      final previousPageNumbers = AppConf().showPageNumbers;
      AppConf().showPageNumbers = true;
      addTearDown(() {
        AppConf().enableVolume = true;
        AppConf().showPageNumbers = previousPageNumbers;
      });
      final reader =
          ReaderProvider(
              state: ComicState(
                id: 'fixture',
                title: 'Fixture',
                chapters: chapters,
                chapter: chapters.first,
                pageNo: 0,
              ),
              fetchImages: (_) => Completer<List<ImageBase>>().future,
              saveReadRecord: (_) async {},
            )
            ..handler.mutate(images)
            ..showToolbar = true;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: reader),
            ChangeNotifierProvider(create: (_) => ListStateProvider()),
          ],
          child: const MaterialApp(home: Reader()),
        ),
      );
      final surface = find.byType(ReaderKeyboardListener);
      final viewportWithChrome = tester.getSize(surface);
      await tester.tapAt(const Offset(201, 437));
      await tester.pump(const Duration(milliseconds: 250));
      final chromeHidden = !reader.showToolbar;
      final viewportWithoutChrome = tester.getSize(surface);
      await tester.pumpWidget(const SizedBox.shrink());
      reader.dispose();
      expect(viewportWithChrome, const Size(402, 874));
      expect(chromeHidden, isTrue);
      expect(viewportWithoutChrome, const Size(402, 874));
      expect(tester.takeException(), isNull);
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
    await tester.tap(find.text('更多'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('阅读模式'));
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
      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('自动阅读'));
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

  testWidgets('chapter and page lead, with secondary tools in More', (
    tester,
  ) async {
    final reader = await pumpBar(tester);
    expect(
      tester.getTopLeft(find.text('第11章')).dy,
      lessThan(tester.getTopLeft(find.text('一本很长很长的漫画名字')).dy),
    );
    expect(find.text('1 / 11').hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel('目录'), findsOneWidget);
    expect(find.text('阅读模式').hitTestable(), findsNothing);
    expect(find.text('自动阅读').hitTestable(), findsNothing);
    await tester.tap(find.text('更多'));
    await tester.pumpAndSettle();
    expect(find.text('阅读模式').hitTestable(), findsOneWidget);
    expect(find.text('自动阅读').hitTestable(), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(reader.showToolbar, isTrue);
    expect(reader.pageNo, 0);
    expect(find.text('更多').hitTestable(), findsOneWidget);
    expect(find.text('自动阅读').hitTestable(), findsNothing);
  });

  testWidgets(
    'non-iOS reader settings keep labels with sliders and scroll at 2x type',
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      AppConf().verticalListWidthRatio = 1;
      await pumpBar(
        tester,
        size: const Size(320, 690),
        textScale: 2,
        reduceTransparency: true,
      );
      final state = tester.element(find.byType(ReaderBottom)).stateReader;
      await tester.tap(find.text('设置'));
      await tester.pumpAndSettle();
      expect(state.settingsSheetPresented, isTrue);

      final settings = find.byType(ReaderSettings);
      Finder inSheet(Finder child) =>
          find.descendant(of: settings, matching: child);
      expect(inSheet(find.byType(IosSlider)), findsNothing);
      expect(inSheet(find.byType(UiKitView)), findsNothing);
      expect(inSheet(find.text('阅读设置')).hitTestable(), findsOneWidget);
      expect(inSheet(find.text('漫画宽度')).hitTestable(), findsOneWidget);
      expect(inSheet(find.text('100% 屏宽')).hitTestable(), findsOneWidget);

      final slider = inSheet(find.byType(CupertinoSlider)).first;
      final title = tester.getRect(inSheet(find.text('漫画宽度')));
      final track = tester.getRect(slider);
      expect(track.height, 44);
      expect(track.top - title.bottom, inInclusiveRange(0, 65));
      await tester.dragFrom(
        track.centerRight - const Offset(18, 0),
        const Offset(-100, 0),
      );
      await tester.pumpAndSettle();
      final width = AppConf().verticalListWidthRatio;
      expect(width, lessThan(1));
      expect(
        inSheet(find.text('${(width * 100).round()}% 屏宽')),
        findsOneWidget,
      );

      final scroller = inSheet(find.byType(Scrollable));
      for (final label in ['条漫菜单区域', '预加载图片']) {
        final finder = inSheet(find.text(label));
        await tester.scrollUntilVisible(finder, 145, scrollable: scroller);
        await tester.pumpAndSettle();
        expect(finder.hitTestable(), findsOneWidget);
      }
      expect(inSheet(find.text('完成')).hitTestable(), findsOneWidget);
      await tester.tap(inSheet(find.text('完成')));
      await tester.pump();
      expect(state.settingsSheetPresented, isTrue);
      await tester.pumpAndSettle();
      expect(settings, findsNothing);
      expect(state.settingsSheetPresented, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'iOS presents one native reader settings sheet and applies validated live changes',
    (tester) async {
      const channel = MethodChannel('cc_comic/reader_settings');
      final messenger = tester.binding.defaultBinaryMessenger;
      final result = Completer<Map<String, Object?>>();
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) {
        calls.add(call);
        return result.future;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      AppConf().verticalListWidthRatio = 1;
      AppConf().enableGesture = true;
      AppConf().enablePageAnimation = true;
      final reader = await pumpBar(tester, reduceTransparency: true);
      final state = tester.element(find.byType(ReaderBottom)).stateReader;

      await tester.tap(find.text('设置'));
      await tester.pumpAndSettle();
      expect(calls.single.method, 'present');
      expect(find.byType(ReaderSettings), findsNothing);
      expect(find.byType(CupertinoSlider), findsNothing);
      expect(state.settingsSheetPresented, isTrue);

      final args = calls.single.arguments as Map;
      final groups = (args['groups'] as List).cast<Map>();
      expect(groups.map((group) => group['title']), ['显示', '翻页', '触控区域', '性能']);
      final rows = {
        for (final group in groups)
          for (final row in (group['rows'] as List).cast<Map>()) row['id']: row,
      };
      expect(rows.length, 10);
      final ranges = {
        for (final row in rows.values)
          if (row['steps'] != null)
            row['id']: (row['min'], row['max'], row['steps']),
      };
      expect(ranges, {
        'comicWidth': (.2, 1.0, 8),
        'scrollDistance': (.3, 1.0, 7),
        'verticalMenuArea': (.1, .8, 7),
        'horizontalMenuArea': (.1, .8, 7),
        'preloadCount': (2.0, 8.0, 6),
      });

      final events = 'cc_comic/reader_settings/${args['session']}';
      Future<void> change(String id, Object? value) async {
        await messenger.handlePlatformMessage(
          events,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('changed', {'id': id, 'value': value}),
          ),
          null,
        );
      }

      await change('comicWidth', 'not a number');
      await change('unknown', false);
      expect(state.verticalListWidthRatio, 1);
      await change('comicWidth', .56);
      await change('tapPaging', false);
      await change('preloadCount', 12);
      await tester.pump();
      expect(state.verticalListWidthRatio, closeTo(.6, .00001));
      expect(AppConf().verticalListWidthRatio, closeTo(.6, .00001));
      expect(AppConf().enableGesture, isFalse);
      expect(AppConf().preloadImageCount, 8);
      expect(reader.preloadController.maxPreloadCount, 8);

      result.complete({'pageAnimation': false});
      await tester.pumpAndSettle();
      expect(AppConf().enablePageAnimation, isFalse);
      expect(state.settingsSheetPresented, isFalse);
      expect(find.text('设置').hitTestable(), findsOneWidget);
      await change('comicWidth', .2);
      expect(state.verticalListWidthRatio, closeTo(.6, .00001));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'iOS native sheet failure restores reader and does not fall back to Flutter sliders',
    (tester) async {
      const channel = MethodChannel('cc_comic/reader_settings');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(code: 'presenter_unavailable');
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await pumpBar(tester, reduceTransparency: true);
      final state = tester.element(find.byType(ReaderBottom)).stateReader;

      await tester.tap(find.text('设置'));
      await tester.pumpAndSettle();
      expect(state.settingsSheetPresented, isFalse);
      expect(find.byType(ReaderSettings), findsNothing);
      expect(find.text('无法打开阅读设置'), findsOneWidget);
      await tester.tap(find.text('好'));
      await tester.pumpAndSettle();
      expect(find.text('设置').hitTestable(), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  for (final size in [const Size(320, 568), const Size(844, 390)]) {
    testWidgets('all reader actions remain reachable at 2x text on $size', (
      tester,
    ) async {
      await pumpBar(tester, size: size, textScale: 2);
      for (final label in ['目录', '设置', '更多']) {
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();
      expect(find.text('阅读模式').hitTestable(), findsOneWidget);
      expect(find.text('自动阅读').hitTestable(), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('设置'));
      await tester.pumpAndSettle();
      expect(find.text('阅读设置'), findsOneWidget);
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();
      expect(find.text('设置').hitTestable(), findsOneWidget);
    });
  }
}
