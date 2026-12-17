import 'dart:async';

import 'package:cc_comic/views/comics/comics_paging.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('cc_comic/ios_ui');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Future<void> mount(
    WidgetTester tester,
    List<int> pages, {
    bool enabled = true,
    bool inset = false,
    bool dark = false,
    int pageCount = 231,
  }) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 620);
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      CupertinoApp(
        theme: CupertinoThemeData(
          brightness: dark ? Brightness.dark : Brightness.light,
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: CupertinoPageScaffold(
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ComicsPagingBar(
                currentPage: 1,
                pages: pageCount,
                enabled: enabled,
                inset: inset,
                onPageChange: pages.add,
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'category and search can jump straight to page 231 and reject invalid input',
    (tester) async {
      for (final inset in [true, false]) {
        final pages = <int>[];
        await mount(tester, pages, inset: inset, dark: !inset);
        await tester.tap(find.text('1 / 231'));
        await tester.pumpAndSettle();
        expect(find.byType(CupertinoPicker), findsNothing);
        expect(find.text('跳转到页码'), findsOneWidget);
        expect(find.text('当前第 1 页，可输入 1–231'), findsOneWidget);
        final input = find.byType(CupertinoTextField);
        final action = find.widgetWithText(CupertinoDialogAction, '跳转');
        expect(input, findsOneWidget);
        expect(
          tester.widget<CupertinoTextField>(input).keyboardType,
          TextInputType.number,
        );
        for (final invalid in ['0', '232', 'abc']) {
          await tester.enterText(input, invalid);
          await tester.pump();
          expect(
            tester.widget<CupertinoDialogAction>(action).onPressed,
            isNull,
          );
          expect(pages, isEmpty);
        }
        await tester.enterText(input, '231');
        await tester.pump();
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(pages, [231]);
        expect(find.byType(CupertinoAlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets('cancel and same page do nothing; prev and next still work', (
    tester,
  ) async {
    final pages = <int>[];
    await mount(tester, pages);
    final current = find.text('1 / 231');
    await tester.tap(current);
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    await tester.tap(current);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoTextField), '1');
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
    expect(pages, isEmpty);
    await tester.tap(find.bySemanticsLabel('下一页'));
    expect(pages, [2]);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'iOS delegates the jump to UIKit and ignores invalid native results',
    (tester) async {
      final pages = <int>[];
      final calls = <MethodCall>[];
      var nextPage = 232;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return nextPage;
      });
      await mount(tester, pages);
      final center = find.bySemanticsLabel('第 1 页，共 231 页');
      await tester.tap(center);
      await tester.pumpAndSettle();
      expect(pages, isEmpty);
      expect(calls.single.method, 'pickPage');
      expect(calls.single.arguments, {
        'currentPage': 1,
        'pages': 231,
        'dark': false,
      });
      nextPage = 187;
      await tester.tap(center);
      await tester.pumpAndSettle();
      expect(pages, [187]);
      expect(calls, hasLength(2));
      expect(find.byType(CupertinoAlertDialog), findsNothing);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'repeated taps cannot open twice, and changed page limits discard the result',
    (tester) async {
      final pages = <int>[];
      final pending = Completer<int?>();
      var opens = 0;
      messenger.setMockMethodCallHandler(channel, (call) {
        opens++;
        return pending.future;
      });
      await mount(tester, pages);
      final center = find.bySemanticsLabel('第 1 页，共 231 页');
      await tester.tap(center);
      await tester.pump();
      await tester.tap(center);
      await tester.pump();
      expect(opens, 1);
      await mount(tester, pages, pageCount: 50);
      pending.complete(187);
      await tester.pumpAndSettle();
      expect(pages, isEmpty);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );
}
