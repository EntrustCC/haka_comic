import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/utils/shared_preferences_util.dart';
import 'package:haka_comic/views/login/login.dart';
import 'package:haka_comic/views/login/widgets/login_form_field.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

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
    await AppConf.initialize();
  });

  testWidgets('settings entries open from the top-right overflow menu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    final router = _buildRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    expect(find.text('API切换'), findsNothing);
    expect(find.text('代理设置'), findsNothing);

    final settingsMenu = find.byTooltip('设置');
    expect(settingsMenu, findsOneWidget);
    expect(tester.getTopRight(settingsMenu).dx, greaterThan(360));
    expect(tester.getTopLeft(settingsMenu).dy, lessThan(80));

    await tester.tap(settingsMenu);
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoActionSheet), findsOneWidget);
    expect(find.text('API切换'), findsOneWidget);
    expect(find.text('代理设置'), findsOneWidget);

    await tester.tap(find.text('API切换'));
    await tester.pumpAndSettle();
    expect(find.text('API settings page'), findsOneWidget);

    router.go('/');
    await tester.pumpAndSettle();
    await tester.tap(settingsMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('代理设置'));
    await tester.pumpAndSettle();
    expect(find.text('Proxy settings page'), findsOneWidget);
  });

  testWidgets('credentials move focus and keep the password reveal toggle', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    final router = _buildRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    final fields = find.byType(CupertinoTextField);
    expect(fields, findsNWidgets(2));

    await tester.tap(fields.at(0));
    await tester.enterText(fields.at(0), 'demo');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(
      tester.widget<CupertinoTextField>(fields.at(1)).focusNode?.hasFocus,
      isTrue,
    );

    await tester.enterText(fields.at(1), 'secret');
    await tester.pump();
    expect(tester.widget<CupertinoTextField>(fields.at(1)).obscureText, isTrue);
    expect(find.byType(LoginPasswordSuffix), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('显示密码'));
    await tester.pump();
    expect(
      tester.widget<CupertinoTextField>(fields.at(1)).obscureText,
      isFalse,
    );
    expect(find.bySemanticsLabel('隐藏密码'), findsOneWidget);
  });

  testWidgets('narrow keyboard layout scrolls without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    final router = _buildRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    final fields = find.byType(CupertinoTextField);
    expect(fields, findsNWidgets(2));
    await tester.tap(fields.at(0));
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}

GoRouter _buildRouter() {
  return GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const Login()),
      GoRoute(
        path: '/api_settings',
        builder: (_, _) => const Scaffold(body: Text('API settings page')),
      ),
      GoRoute(
        path: '/proxy_settings',
        builder: (_, _) => const Scaffold(body: Text('Proxy settings page')),
      ),
      GoRoute(
        path: '/register',
        builder: (_, _) => const Scaffold(body: Text('Register page')),
      ),
    ],
  );
}
