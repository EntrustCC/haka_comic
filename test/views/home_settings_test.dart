import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActionSheet,
        CupertinoAlertDialog,
        CupertinoSlider,
        CupertinoTabBar;
import 'package:flutter_test/flutter_test.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/network/models.dart' as net;
import 'package:cc_comic/network/utils.dart' show ImageQuality;
import 'package:cc_comic/providers/theme_color_provider.dart';
import 'package:cc_comic/providers/theme_mode_provider.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/common.dart' as platform;
import 'package:cc_comic/utils/shared_preferences_util.dart';
import 'package:cc_comic/views/categories/categories.dart';
import 'package:cc_comic/views/categories/categories_view.dart';
import 'package:cc_comic/views/categories/category_navigation.dart';
import 'package:cc_comic/views/home/navigation.dart';
import 'package:cc_comic/views/settings/browse_mode.dart';
import 'package:cc_comic/views/settings/settings.dart';
import 'package:cc_comic/views/settings/visible_categories.dart';
import 'package:cc_comic/views/settings/webdav.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    final original = platform.isIOS;
    platform.isIOS = true;
    addTearDown(() => platform.isIOS = original);
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    SharedPreferencesUtil.prefsWithCache =
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(),
        );
    AppConf()
      ..themeMode = 'System'
      ..primaryColor = 'System'
      ..imageQuality = ImageQuality.original
      ..comicBlockMode = ComicBlockMode.detailed
      ..pagination = true
      ..scale = 1
      ..visibleCategories = [];
  });

  Future<void> pump(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(390, 844),
    double scale = 1,
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeModeProvider()),
          ChangeNotifierProvider(create: (_) => ThemeColorProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.material(brightness),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final target = find.text(text).last;
    await Scrollable.ensureVisible(tester.element(target), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('iOS category shortcuts, editing and refresh survive an error', (
    tester,
  ) async {
    var edits = 0;
    var refreshes = 0;
    CategoryShortcut? selected;
    await pump(
      tester,
      Scaffold(
        body: CategoriesView(
          shortcuts: CategoryShortcut.values,
          categories: const [],
          error: StateError('offline'),
          onRefresh: () async {
            refreshes++;
          },
          onRetry: () => refreshes++,
          onEdit: () => edits++,
          onOpenShortcut: (item) => selected = item,
          onOpenCategory: (_) {},
        ),
      ),
      size: const Size(320, 680),
      scale: 1.5,
    );
    await tester.tap(find.text('留言板'));
    expect(selected, CategoryShortcut.comments);
    await tap(tester, '编辑');
    expect(edits, 1);
    await tap(tester, '加载失败，点按重试');
    expect(refreshes, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone shortcuts align and bottom tabs survive rotation', (
    tester,
  ) async {
    int? selected;
    await pump(
      tester,
      Scaffold(
        body: Categories(
          fetch: () async => net.CategoriesResponse(categories: []),
        ),
        bottomNavigationBar: AppNavigationBar(
          selectedIndex: 0,
          onDestinationSelected: (i) => selected = i,
        ),
      ),
    );
    expect(
      tester.getCenter(find.text('排行榜')).dy,
      tester.getCenter(find.text('随机本子')).dy,
    );
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoTabBar), findsOneWidget);
    for (final label in ['搜索', '通知', '设置']) {
      expect(find.byTooltip(label).hitTestable(), findsOneWidget);
    }
    await tester.tap(find.text('我的'));
    expect(selected, 1);
  });

  testWidgets('home keeps the last category result when refreshing fails', (
    tester,
  ) async {
    AppConf().visibleCategories = ['排行榜'];
    var loads = 0;
    await pump(
      tester,
      Scaffold(
        body: Categories(
          fetch: () async {
            if (++loads == 2) throw StateError('offline');
            return net.CategoriesResponse(
              categories: [
                net.Category(
                  title: '全彩',
                  description: '',
                  thumb: net.ImageDetail(
                    fileServer: '',
                    path: 'cover',
                    originalName: 'cover',
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 450));
    await tester.pumpAndSettle();
    expect(find.text('选择分类'), findsOneWidget);
    expect(find.text('分类加载失败'), findsNothing);
    await tap(tester, '刷新失败，轻点重试');
    expect(loads, 3);
    expect(find.text('刷新失败，轻点重试'), findsNothing);
  });

  testWidgets(
    'large text and dark appearance keep all phone shortcuts tappable',
    (tester) async {
      await pump(
        tester,
        Scaffold(
          body: Categories(
            fetch: () async => net.CategoriesResponse(categories: []),
          ),
          bottomNavigationBar: AppNavigationBar(
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
        size: const Size(320, 568),
        scale: 2,
        brightness: Brightness.dark,
      );
      for (final label in ['排行榜', '留言板', '最近更新', '随机本子']) {
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      expect(
        tester.getCenter(find.text('排行榜')).dy,
        lessThan(tester.getCenter(find.text('最近更新')).dy),
      );
      expect(find.text('我的').hitTestable(), findsOneWidget);
    },
  );

  testWidgets(
    'appearance is localized without changing stored values, cancel keeps the selection',
    (tester) async {
      await pump(tester, const Settings(), brightness: Brightness.dark);
      expect(find.text('跟随系统'), findsOneWidget);
      expect(find.text('默认蓝色'), findsOneWidget);
      expect(find.text('下载位置'), findsNothing);
      await tap(tester, '主题模式');
      expect(find.byType(CupertinoActionSheet), findsOneWidget);
      await tap(tester, '深色');
      expect(AppConf().themeMode, 'Dark');
      expect(find.text('深色'), findsOneWidget);
      await tap(tester, '主题颜色');
      await tap(tester, '粉色');
      expect(AppConf().primaryColor, 'Pink');
      await tap(tester, '主题颜色');
      await tap(tester, '取消');
      expect(AppConf().primaryColor, 'Pink');
    },
  );

  testWidgets(
    'simple mode exposes cover scale; pagination and quality persist separately',
    (tester) async {
      await pump(tester, const Settings());
      expect(find.byType(CupertinoSlider), findsNothing);
      await tap(tester, '列表样式');
      await tap(tester, '简洁');
      expect(AppConf().comicBlockMode, ComicBlockMode.simple);
      expect(find.byType(CupertinoSlider), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      final track = tester.getRect(find.byType(CupertinoSlider));
      final thumb = Offset(track.left + track.width / 3, track.center.dy);
      await tester.dragFrom(thumb, const Offset(60, 0));
      await tester.pumpAndSettle();
      expect(AppConf().scale, greaterThan(1));
      await tap(tester, '重置');
      expect(AppConf().scale, 1);
      await tap(tester, '列表加载方式');
      await tap(tester, '连续滚动');
      expect(AppConf().pagination, isFalse);
      await tap(tester, '图片质量');
      await tap(tester, '高');
      expect(AppConf().imageQuality, ImageQuality.high);
      await tap(tester, '列表样式');
      await tap(tester, '详细');
      expect(find.byType(CupertinoSlider), findsNothing);
    },
  );

  testWidgets(
    'compact settings protect password input and require confirmation for cache and logout',
    (tester) async {
      await pump(
        tester,
        const Settings(),
        size: const Size(320, 568),
        scale: 2,
        brightness: Brightness.dark,
      );
      await tap(tester, '修改密码');
      final fields = tester.widgetList<EditableText>(find.byType(EditableText));
      expect(fields, hasLength(2));
      expect(fields.every((field) => field.obscureText), isTrue);
      expect(find.text('当前密码'), findsOneWidget);
      expect(find.text('新密码'), findsOneWidget);
      await tap(tester, '取消');
      for (final label in ['清理缓存', '退出登录']) {
        await tap(tester, label);
        expect(
          find.byType(CupertinoAlertDialog),
          findsOneWidget,
          reason: label,
        );
        await tap(tester, '取消');
        expect(find.byType(CupertinoAlertDialog), findsNothing);
      }
    },
  );

  testWidgets('select all resets the custom category filter', (tester) async {
    AppConf().visibleCategories = ['留言板'];
    await pump(tester, const VisibleCategories());
    await tap(tester, '全选');
    expect(AppConf().visibleCategories, isEmpty);
    await tap(tester, '排行榜');
    expect(AppConf().visibleCategories, isNot(contains('排行榜')));
    expect(AppConf().visibleCategories, contains('留言板'));
  });

  testWidgets('WebDAV restore needs confirmation before accessing a server', (
    tester,
  ) async {
    AppConf()
      ..webdavUrl = 'https://example.invalid'
      ..webdavUser = 'tester'
      ..webdavPassword = 'placeholder';
    await pump(
      tester,
      const WebDAV(),
      size: const Size(320, 568),
      scale: 2,
      brightness: Brightness.dark,
    );
    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
      isTrue,
    );
    await tap(tester, '操作');
    await tap(tester, '恢复备份');
    await tap(tester, '恢复备份');
    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    await tap(tester, '取消');
    expect(find.byType(CupertinoAlertDialog), findsNothing);
  });
}
