import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haka_comic/widgets/button.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('button loading indicator uses the iOS activity indicator', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Button.filled(isLoading: true, child: Text('发送'))),
      ),
    );

    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
