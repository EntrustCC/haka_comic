import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/providers/theme_color_provider.dart';
import 'package:cc_comic/providers/theme_mode_provider.dart';
import 'package:cc_comic/utils/shared_preferences_util.dart';
import 'package:cc_comic/views/settings/browse_mode.dart';
import 'package:cc_comic/views/settings/ios_app_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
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
      ..themeMode = 'System'
      ..primaryColor = 'System'
      ..comicBlockMode = ComicBlockMode.detailed
      ..scale = 1
      ..needAuth = false;
  });

  testWidgets(
    'native settings snapshot preserves behavior and rejects invalid events',
    (tester) async {
      String? route;
      late List<Map<String, Object?>> sections;
      late void Function(String, Object?) select;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeColorProvider()),
            ChangeNotifierProvider(create: (_) => ThemeModeProvider()),
          ],
          child: MaterialApp(
            home: IosAppSettings(
              onOpen: (path) async {
                route = path;
              },
              surface: (_, data, onSelect) {
                sections = data;
                select = onSelect;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Map<String, Object?> row(String id) => sections
          .expand((group) => group['rows'] as List<Map<String, Object?>>)
          .singleWhere((item) => item['id'] == id);
      expect(sections.map((group) => group['title']), [
        '外观',
        '浏览与阅读',
        '网络与存储',
        '账号与隐私',
        '其他',
        '',
      ]);
      expect(row('appearance')['value'], '跟随系统');
      expect(row('api')['kind'], 'route');
      expect(row('clear')['kind'], 'action');
      expect(row('logout')['kind'], 'destructive');
      expect(row('identity')['kind'], 'toggle');

      select('appearance', 91);
      select('identity', 'true');
      expect(AppConf().themeMode, 'System');
      expect(AppConf().needAuth, isFalse);

      select('appearance', 2);
      select('identity', true);
      await tester.pump();
      expect(AppConf().themeMode, 'Dark');
      expect(AppConf().needAuth, isTrue);
      expect(row('appearance')['value'], '深色');
      expect(row('identity')['checked'], isTrue);

      select('layout', 0);
      await tester.pump();
      expect(row('coverScale')['value'], '100%');
      select('coverScale', 1.47);
      await tester.pump();
      expect(row('coverScale')['value'], '150%');
      select('resetCover', null);
      await tester.pump();
      expect(AppConf().scale, 1);
      select('proxy', null);
      expect(route, '/proxy_settings');
    },
  );
}
