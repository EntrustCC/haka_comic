import 'dart:async';

import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/config/project.dart';
import 'package:cc_comic/config/setup_config.dart';
import 'package:cc_comic/network/utils.dart';
import 'package:cc_comic/utils/shared_preferences_util.dart';
import 'package:cc_comic/views/about/about.dart';
import 'package:cc_comic/views/settings/api_settings.dart';
import 'package:cc_comic/views/settings/block_settings.dart';
import 'package:cc_comic/widgets/ios/ios_settings_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:version/version.dart';

void main() {
  late Map<String, Object?> state;
  late NativeSettingAction select;
  Widget capture(Map<String, Object?> data, NativeSettingAction action) {
    state = data;
    select = action;
    return const SizedBox.expand();
  }

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    SharedPreferencesUtil.prefsWithCache =
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(),
        );
    SetupConf.appVersion = Version.parse('1.2.8+1029');
  });

  testWidgets('About uses trusted destinations and ignores repeat checks', (
    tester,
  ) async {
    final opened = <Uri>[];
    final response = Completer<Version?>();
    var requests = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: About(
          nativeBuilder: capture,
          open: (uri) async {
            opened.add(uri);
            return true;
          },
          check: () {
            requests++;
            return response.future;
          },
        ),
      ),
    );
    expect(state['page'], 'about');
    expect(state['version'], '1.2.8+1029');
    select('automatic', false);
    select('repository', 'https://invalid.example');
    select('builds', null);
    select('check', null);
    select('check', null);
    await tester.pump();
    expect(AppConf().checkUpdate, isFalse);
    expect(opened, [Project.home, Project.iosBuilds]);
    expect(requests, 1);
    expect(state['checking'], isTrue);
    response.complete(null);
    await tester.pumpAndSettle();
    expect(state['status'], '当前已是最新版本');
  });

  testWidgets('native API selection allows only known servers', (tester) async {
    AppConf().api = Api.go2778;
    await tester.pumpWidget(
      MaterialApp(home: ApiSettings(nativeBuilder: capture)),
    );
    expect(state['page'], 'api');
    expect(state['selection'], Api.go2778.name);
    select('server', 'other');
    expect(AppConf().api, Api.go2778);
    select('server', Api.picacomic.name);
    await tester.pump();
    expect(state['selection'], Api.picacomic.name);
    expect(AppConf().api, Api.picacomic);
    final stale = select;
    await tester.pumpWidget(const SizedBox.shrink());
    stale('server', Api.go2778.name);
    expect(AppConf().api, Api.picacomic);
  });

  test('block entries use the same length and duplicate rules as Flutter', () {
    expect(blockEntryError('标签', '甲', []), isNotNull);
    expect(blockEntryError('标签', '甲乙', ['甲乙']), contains('已存在'));
    expect(blockEntryError('关键词', '甲乙', []), isNull);
    expect(blockEntryError('关键词', '甲' * 21, []), isNotNull);
  });
}
