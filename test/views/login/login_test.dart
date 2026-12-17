import 'dart:async';

import 'package:flutter/services.dart' show MethodCall;
import 'package:cc_comic/network/models.dart' show LoginResponse;
import 'package:cc_comic/router/app_router.dart' show logout;
import 'package:cc_comic/views/login/widgets/ios_credentials.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/utils/shared_preferences_util.dart';
import 'package:cc_comic/views/login/login.dart';
import 'package:cc_comic/views/login/widgets/login_form_field.dart';
import 'package:cc_comic/views/settings/logout.dart';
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
  testWidgets('a stale logout confirmation cannot sign out a new session', (
    tester,
  ) async {
    AppConf().token = 'first-session';
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Logout())));
    await tester.tap(find.text('退出登录'));
    await tester.pumpAndSettle();
    AppConf().token = 'second-session';
    await tester.tap(find.widgetWithText(CupertinoDialogAction, '退出登录'));
    await tester.pumpAndSettle();
    expect(AppConf().token, 'second-session');
    expect(tester.takeException(), isNull);
  });

  testWidgets('logout clears the session once and removes protected routes', (
    tester,
  ) async {
    AppConf().token = 'active';
    await SharedPreferencesUtil.prefsWithCache.setString('password', 'fixture');
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('Root')),
        ),
        GoRoute(
          path: '/settings',
          builder: (_, _) => const Scaffold(body: Logout()),
        ),
        GoRoute(path: '/login', builder: (_, _) => const Login()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.push('/settings');
    await tester.pumpAndSettle();
    await tester.tap(find.text('退出登录'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CupertinoDialogAction, '退出登录'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/login');
    expect(router.canPop(), isFalse);
    expect(AppConf().isLogged, isFalse);
    expect(SharedPreferencesUtil.prefsWithCache.getString('password'), isNull);
    expect(SharedPreferencesUtil.prefsWithCache.getString('token'), isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login never restores a stale password from preferences', (
    tester,
  ) async {
    await SharedPreferencesUtil.prefsWithCache.setString('password', 'fixture');
    await AppConf.initialize();
    await tester.pumpWidget(const MaterialApp(home: Login()));
    final password = tester.widget<CupertinoTextField>(
      find.byType(CupertinoTextField).last,
    );
    expect(password.controller!.text, isEmpty);
    expect(password.autofillHints, [AutofillHints.password]);
    expect(tester.takeException(), isNull);
  });

  test('native password fill submits the pair atomically and rejects incomplete input', () async {
    final submissions = <(String, String)>[];
    final native = IosCredentials(
      onSubmit: (name, password) async {
        submissions.add((name, password));
        return true;
      },
    );
    expect(
      await native.handleSubmit(
        const MethodCall('submit', {'account': 'demo'}),
      ),
      isFalse,
    );
    expect(
      await native.handleSubmit(
        const MethodCall('submit', {'password': 'fixture'}),
      ),
      isFalse,
    );
    expect(submissions, isEmpty);
    expect(
      await native.handleSubmit(
        const MethodCall('submit', {
          'account': '  demo ',
          'password': '  fixture  ',
        }),
      ),
      isTrue,
    );
    expect(submissions, [('demo', '  fixture  ')]);
  });

  testWidgets(
    'failed sign-in can retry, duplicate taps do not resubmit, no password persisted',
    (tester) async {
      final pending = Completer<LoginResponse>();
      var calls = 0;
      final router = GoRouter(
        initialLocation: '/login',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('Home')),
          ),
          GoRoute(
            path: '/login',
            builder: (_, _) => Login(
              signIn: (payload) async {
                calls++;
                if (calls == 1) throw '账号或密码不正确';
                return pending.future;
              },
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      final fields = find.byType(CupertinoTextField);
      await tester.enterText(fields.first, 'reader');
      await tester.enterText(fields.last, 'fixture');
      await tester.pump();
      await tester.tap(find.text('登录'));
      await tester.pumpAndSettle();
      expect(find.text('账号或密码不正确，请重试'), findsOneWidget);
      expect(AppConf().isLogged, isFalse);
      expect(
        SharedPreferencesUtil.prefsWithCache.getString('password'),
        isNull,
      );
      await tester.tap(find.text('登录'));
      await tester.tap(find.text('登录'));
      await tester.pump();
      expect(calls, 2);
      pending.complete(LoginResponse(token: 'synthetic-session'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/');
      expect(AppConf().isLogged, isTrue);
      expect(
        SharedPreferencesUtil.prefsWithCache.getString('password'),
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('login completion after disposal does not restore a session', (
    tester,
  ) async {
    final pending = Completer<LoginResponse>();
    await tester.pumpWidget(
      MaterialApp(home: Login(signIn: (_) => pending.future)),
    );
    final fields = find.byType(CupertinoTextField);
    await tester.enterText(fields.first, 'reader');
    await tester.enterText(fields.last, 'fixture');
    await tester.pump();
    await tester.tap(find.text('登录'));
    await tester.pumpWidget(const SizedBox.shrink());
    pending.complete(LoginResponse(token: 'expired'));
    await tester.pump();
    expect(AppConf().isLogged, isFalse);
    expect(tester.takeException(), isNull);
  });

  test('a delayed response from a prior login cannot end a fresh session', () {
    AppConf().token = 'temporary';
    final oldSession = AppConf().sessionRevision;
    AppConf().token = 'temporary';
    logout(expectedRevision: oldSession);
    expect(AppConf().isLogged, isTrue);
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
