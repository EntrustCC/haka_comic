import 'package:cc_comic/widgets/ios/ios_grouped_section.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/utils/shared_preferences_util.dart';
import 'package:cc_comic/views/settings/blacklist.dart';
import 'package:cc_comic/views/settings/block_settings.dart';
import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoSlidingSegmentedControl;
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
      'blacklist': ['全彩'],
    });
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'blacklist': ['全彩'],
        });
    SharedPreferencesUtil.prefsWithCache =
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(),
        );
    AppConf().blacklist = ['全彩'];
  });

  testWidgets('blacklist uses inset rows and preserves category toggles', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Blacklist()));

    expect(find.byType(IosGroupedSection), findsOneWidget);
    expect(find.byType(GridView), findsNothing);
    expect(find.text('已屏蔽 1 项'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNothing);
    expect(find.text('全彩'), findsOneWidget);

    await tester.tap(find.text('全彩'));
    await tester.pump();

    expect(AppConf().blacklist, isNot(contains('全彩')));

    await tester.tap(find.text('長篇'));
    await tester.pump();

    expect(AppConf().blacklist, contains('長篇'));
  });
  testWidgets('content filters use Cupertino segments on a narrow screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: const BlockSettings(),
      ),
    );
    expect(find.byType(IosPageScaffold), findsOneWidget);
    expect(find.byType(CupertinoSlidingSegmentedControl<int>), findsOneWidget);
    expect(find.text('标题关键词').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
