import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/widgets/ios/ios_menu_button.dart';

void main() {
  testWidgets('selecting an option returns its id and closes the menu', (
    tester,
  ) async {
    String? selection;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: IosMenuButton(
            tooltip: '阅读方式',
            items: const [
              IosMenuItem(id: 'vertical', title: '连续阅读', selected: true),
              IosMenuItem(id: 'horizontal', title: '横向阅读'),
            ],
            onSelected: (id) => selection = id,
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('阅读方式'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('横向阅读'));
    await tester.pumpAndSettle();
    expect(selection, 'horizontal');
    expect(find.byType(CupertinoActionSheet), findsNothing);
  });

  testWidgets('cancelling and disabled entries do not dispatch an action', (
    tester,
  ) async {
    var selections = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: IosMenuButton(
            items: const [
              IosMenuItem(id: 'delete', title: '删除', enabled: false),
            ],
            onSelected: (_) => selections++,
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('更多'));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.text('删除')));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActionSheet), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(selections, 0);
  });
}
