import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/widgets/ios/ios_page_scaffold.dart';

void main() {
  testWidgets('a titleless page keeps its navigation action accessible', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: IosPageScaffold(
          trailing: CupertinoButton(
            onPressed: () => taps++,
            child: const Text('设置'),
          ),
          body: const Text('账号登录'),
        ),
      ),
    );
    await tester.tap(find.text('设置'));
    expect(taps, 1);
  });

  testWidgets('Cupertino back action returns to the previous route', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: CupertinoButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const IosPageScaffold(title: '设置', body: Text('设置内容')),
                ),
              ),
              child: const Text('打开设置'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CupertinoNavigationBarBackButton));
    await tester.pumpAndSettle();
    expect(find.text('打开设置'), findsOneWidget);
    expect(find.text('设置内容'), findsNothing);
  });
}
