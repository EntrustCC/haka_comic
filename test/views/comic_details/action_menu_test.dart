import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/views/comic_details/action_button.dart';
import 'package:cc_comic/views/comic_details/comic_actions.dart';
import 'package:cc_comic/views/comic_details/icon_text.dart';
import 'package:cc_comic/views/comic_details/local_folders.dart';
import 'package:cc_comic/widgets/ios/ios_menu_button.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('VoiceOver can activate a detail action exactly once', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.material(Brightness.light),
        home: Scaffold(
          body: DetailAction(
            icon: const Icon(Icons.bookmark),
            label: '收藏',
            onPressed: () => taps++,
          ),
        ),
      ),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('收藏'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    node.owner!.performAction(node.id, SemanticsAction.tap);
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('long detail counts fit narrow columns at accessibility size', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: SizedBox(
              width: 112,
              child: IconText(
                icon: Icon(Icons.bookmark, size: 16),
                text: '1234567890',
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(IconText)).width, 112);
  });

  for (final brightness in Brightness.values) {
    testWidgets('detail menu remains actionable after rotation: $brightness', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      final selected = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.material(brightness),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.4),
              padding: const EdgeInsets.only(top: 24, bottom: 20),
            ),
            child: child!,
          ),
          home: Scaffold(
            appBar: AppBar(
              actions: [
                ComicMoreMenu(
                  onCopyTitle: () => selected.add('copy'),
                  onChooseFolder: () => selected.add('folder'),
                ),
              ],
            ),
            body: const Text('详情仍在'),
          ),
        ),
      );
      final nativeMenu = tester.widget<IosMenuButton>(
        find.byType(IosMenuButton),
      );
      expect(nativeMenu.items.map((item) => item.id), ['copy', 'folder']);
      expect(
        nativeMenu.items.every((item) => item.systemImage != null),
        isTrue,
      );
      final more = find.byTooltip('更多操作');
      expect(tester.getSize(more).shortestSide, greaterThanOrEqualTo(44));
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.text('复制标题').hitTestable(), findsOneWidget);
      expect(find.text('放入收藏夹').hitTestable(), findsOneWidget);
      tester.view.physicalSize = const Size(568, 320);
      await tester.pumpAndSettle();
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(selected, isEmpty);
      expect(find.text('详情仍在'), findsOneWidget);
      tester.view.physicalSize = const Size(320, 568);
      await tester.pumpAndSettle();
      for (final label in ['复制标题', '放入收藏夹']) {
        await tester.tap(more);
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(find.text('详情仍在'), findsOneWidget);
        expect(find.text('取消'), findsNothing);
      }
      expect(selected, ['copy', 'folder']);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('folder name dialog only dismisses itself on submit and cancel', (
    tester,
  ) async {
    final results = <String?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  results.add(await promptFolderName(context)),
              child: const Text('添加'),
            ),
          ),
        ),
      ),
    );
    for (final submit in [false, true]) {
      await tester.tap(find.text('添加'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), '  在读  ');
      if (submit) {
        await tester.testTextInput.receiveAction(TextInputAction.done);
      } else {
        await tester.tap(find.text('取消'));
      }
      await tester.pumpAndSettle();
      expect(find.text('添加'), findsOneWidget);
      expect(find.byType(EditableText), findsNothing);
    }
    expect(results, [null, '在读']);
    expect(tester.takeException(), isNull);
  });
}
