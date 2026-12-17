import 'package:cc_comic/providers/user_provider.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/views/categories/categories.dart';
import 'package:cc_comic/views/home/home.dart';
import 'package:cc_comic/views/home/navigation.dart';
import 'package:cc_comic/views/mine/mine.dart';
import 'package:cc_comic/widgets/ios/ios_home_bar.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoApp, UiKitView;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'overlaid UIKit tabs get the touch before release, and content above stays interactive',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      final viewIds = <String, int>{};
      final received = <int>[];
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        if (call.method == 'create') {
          final data = call.arguments as Map<Object?, Object?>;
          final id = data['id'] as int;
          final type = data['viewType'] as String;
          viewIds[type] = id;
          if (type == 'cc_comic/ios_home_bar') {
            messenger.setMockMethodCallHandler(
              MethodChannel('cc_comic/ios_home_bar/$id'),
              (_) async => null,
            );
          }
        } else if (call.method == 'acceptGesture') {
          received.add((call.arguments as Map<Object?, Object?>)['id'] as int);
        }
        return null;
      });
      await tester.pumpWidget(
        CupertinoApp(
          home: Stack(
            fit: StackFit.expand,
            children: [
              const UiKitView(viewType: 'cc_comic/discovery'),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 84,
                child: IosHomeBar(
                  kind: IosHomeBarKind.tabs,
                  selectedIndex: 0,
                  onSelected: (_) {},
                  onAction: (_) {},
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pump();

      final size = tester.view.physicalSize / tester.view.devicePixelRatio;
      final mine = Offset(size.width * .75, size.height - 45);
      final tabTouch = await tester.startGesture(mine);
      await tester.pump();
      final acceptedOnDown = List<int>.of(received);
      await tabTouch.up();
      expect(acceptedOnDown, [viewIds['cc_comic/ios_home_bar']]);

      received.clear();
      final contentTouch = await tester.startGesture(
        Offset(mine.dx, size.height - 96),
      );
      await tester.pump();
      await contentTouch.up();
      expect(received, [viewIds['cc_comic/discovery']]);
    },
  );

  testWidgets(
    'UIKit tab selection switches the real Home body and can switch back',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(402, 874);
      addTearDown(tester.view.reset);
      final messenger = tester.binding.defaultBinaryMessenger;
      var tabId = -1;
      late ValueChanged<int> selectHomeTab;
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        if (call.method == 'create') {
          final args = call.arguments as Map<Object?, Object?>;
          tabId = args['id'] as int;
          messenger.setMockMethodCallHandler(
            MethodChannel('cc_comic/ios_home_bar/$tabId'),
            (_) async => null,
          );
        }
        return null;
      });

      // Flutter's host test does not load UIKit. Embed the production bridge
      // above the real Home and bind the same callback its nav normally uses.
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => UserProvider(),
          child: MaterialApp(
            theme: AppTheme.material(Brightness.light),
            home: Stack(
              fit: StackFit.expand,
              children: [
                const Home(),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 84,
                  child: IosHomeBar(
                    kind: IosHomeBarKind.tabs,
                    selectedIndex: 0,
                    onSelected: (index) => selectHomeTab(index),
                    onAction: (_) {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      selectHomeTab = tester
          .widget<AppNavigationBar>(find.byType(AppNavigationBar))
          .onDestinationSelected;
      expect(tabId, greaterThanOrEqualTo(0));
      expect(find.byType(Categories), findsOneWidget);
      expect(find.byType(Mine), findsNothing);

      Future<void> nativeSelect(int index) async {
        await messenger.handlePlatformMessage(
          'cc_comic/ios_home_bar/$tabId',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('selected', index),
          ),
          null,
        );
        await tester.pump();
      }

      await nativeSelect(1);
      expect(find.byType(Mine), findsOneWidget);
      expect(find.text('阅读资料库'), findsOneWidget);
      expect(find.byType(Categories), findsNothing);

      await nativeSelect(-1);
      expect(find.byType(Mine), findsOneWidget);

      await nativeSelect(0);
      expect(find.byType(Categories), findsOneWidget);
      expect(find.byType(Mine), findsNothing);

      // Let Flutter's test HTTP transport finish the background requests
      // before teardown; the tab flow does not depend on backend responses.
      await tester.pump(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 30));
    },
  );
}
