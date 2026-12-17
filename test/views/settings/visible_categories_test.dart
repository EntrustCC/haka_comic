import 'package:cc_comic/widgets/ios/ios_grouped_section.dart';
import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/utils/shared_preferences_util.dart';
import 'package:cc_comic/views/settings/visible_categories.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues({
      'visibleCategories': ['排行榜'],
    });
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'visibleCategories': ['排行榜'],
        });
    SharedPreferencesUtil.prefsWithCache =
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(),
        );
    AppConf().visibleCategories = ['排行榜'];
  });

  testWidgets(
    'visible categories use inset selection rows and preserve stored selections',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: VisibleCategories()));

      expect(find.byType(IosPageScaffold), findsOneWidget);
      expect(find.byType(IosGroupedSection), findsOneWidget);
      expect(find.byType(GridView), findsNothing);
      expect(find.text('已选 1 项'), findsOneWidget);
      expect(find.byType(SwitchListTile), findsNothing);
      expect(find.text('排行榜'), findsOneWidget);

      await tester.tap(find.text('排行榜'));
      await tester.pump();

      expect(AppConf().visibleCategories, isNot(contains('排行榜')));

      await tester.tap(find.text('全彩'));
      await tester.pump();

      expect(AppConf().visibleCategories, contains('全彩'));
    },
  );
  testWidgets(
    'native category page keeps independent choices and the all sentinel',
    (tester) async {
      late Map<String, Object?> snapshot;
      late void Function(String, String?) select;
      await tester.pumpWidget(
        MaterialApp(
          home: VisibleCategories(
            nativeBuilder: (context, model, handle) {
              snapshot = model;
              select = handle;
              return const SizedBox.expand();
            },
          ),
        ),
      );

      expect(snapshot['categories'], categories);
      expect(snapshot['selected'], ['排行榜']);
      expect(snapshot['summary'], '已选 1 项');
      expect(AppConf().visibleCategories, ['排行榜']);

      select('toggle', 'internal-route-is-not-a-category');
      await tester.pump();
      expect(AppConf().visibleCategories, ['排行榜']);

      select('toggle', '留言板');
      await tester.pump();
      expect(AppConf().visibleCategories, ['排行榜', '留言板']);
      expect(snapshot['summary'], '已选 2 项');
      select('toggle', '排行榜');
      await tester.pump();
      expect(AppConf().visibleCategories, ['留言板']);
      select('toggle', '留言板');
      await tester.pump();
      expect(snapshot['selected'], isEmpty);
      expect(snapshot['summary'], '未选择分类，首页将显示全部分类。');
      expect(AppConf().visibleCategories, isEmpty);

      select('all', null);
      await tester.pump();
      expect(snapshot['selected'], categories);
      expect(snapshot['all'], isTrue);
      expect(AppConf().visibleCategories, isEmpty);
    },
  );
}
