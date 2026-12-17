import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActionSheet, CupertinoIcons;
import 'package:flutter_test/flutter_test.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/views/settings/widgets/block.dart';
import 'package:cc_comic/views/settings/widgets/menu_list_tile.dart';
import 'package:cc_comic/widgets/ios/ios_menu_button.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('choice row keeps a single label and decodes typed selections', (
    tester,
  ) async {
    final selected = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Block(
            title: '浏览与阅读',
            children: [
              MenuListTile<bool>.withValue(
                icon: CupertinoIcons.arrow_up_arrow_down,
                title: '列表加载方式',
                current: true,
                options: const {true: '分页加载', false: '连续滚动'},
                onSelected: selected.add,
              ),
              MenuListTile.withAction(title: '首页分类', onTap: () {}),
            ],
          ),
        ),
      ),
    );
    final menu = tester.widget<IosMenuButton>(find.byType(IosMenuButton));
    expect(menu.tooltip, '列表加载方式');
    expect(menu.semanticValue, '分页加载');
    expect(menu.items.singleWhere((item) => item.selected).title, '分页加载');
    expect(find.bySemanticsLabel(RegExp('列表加载方式')), findsOneWidget);
    expect(
      tester.getSize(find.byType(IosMenuButton)).height,
      greaterThanOrEqualTo(44),
    );
    menu.onSelected('invalid');
    menu.onSelected(menu.items.first.id);
    expect(selected, isEmpty);
    menu.onSelected(menu.items.last.id);
    expect(selected, [false]);
  });

  testWidgets('compact dark settings keep their readable fallback and cancel', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.material(Brightness.dark),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: Block(
            title: '外观',
            children: [
              MenuListTile<int>.withValue(
                title: '主题模式',
                icon: CupertinoIcons.circle_lefthalf_fill,
                current: 0,
                options: const {0: '跟随系统', 1: '浅色', 2: '深色'},
                onSelected: (value) => selected = value,
              ),
            ],
          ),
        ),
      ),
    );
    expect(
      tester.getTopLeft(find.text('主题模式')).dy,
      lessThan(tester.getTopLeft(find.text('跟随系统')).dy),
    );
    await tester.tap(find.text('主题模式'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActionSheet), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(selected, 0);
    await tester.tap(find.text('跟随系统'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('深色'));
    await tester.pumpAndSettle();
    expect(selected, 2);
    expect(tester.takeException(), isNull);
  });
}
