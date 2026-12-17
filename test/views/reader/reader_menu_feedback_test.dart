import 'package:cc_comic/router/route_observer.dart';
import 'package:cc_comic/views/reader/widgets/reader_menu_feedback.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const channel = MethodChannel('cc_comic/ios_ui');
  late List<MethodCall> calls;
  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return true;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('only announces actual reader lock changes and removes on exit', (
    tester,
  ) async {
    final lock = ValueNotifier(true);
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [routeObserver],
        home: ValueListenableBuilder(
          valueListenable: lock,
          builder: (_, locked, _) => ReaderMenuFeedback(locked: locked),
        ),
      ),
    );
    expect(calls, isEmpty);

    lock.value = false;
    await tester.pump();
    expect(calls.single.method, 'showReaderMenuFeedback');
    final args = calls.single.arguments as Map;
    expect(args['locked'], false);

    lock.value = false;
    await tester.pump();
    expect(calls.length, 1);

    lock.value = true;
    await tester.pump();
    expect(calls.last.arguments, {'owner': args['owner'], 'locked': true});

    await tester.pumpWidget(const SizedBox.shrink());
    expect(calls.last.method, 'hideReaderMenuFeedback');
    expect(calls.last.arguments, args['owner']);
    lock.dispose();
  });

  testWidgets(
    'covered reader clears feedback and does not announce offscreen',
    (tester) async {
      final lock = ValueNotifier(false);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          navigatorObservers: [routeObserver],
          home: ValueListenableBuilder(
            valueListenable: lock,
            builder: (_, locked, _) => ReaderMenuFeedback(locked: locked),
          ),
        ),
      );

      lock.value = true;
      await tester.pump();
      navigator.currentState!.push<void>(
        MaterialPageRoute<void>(builder: (_) => const SizedBox.shrink()),
      );
      await tester.pumpAndSettle();
      expect(calls.map((call) => call.method), [
        'showReaderMenuFeedback',
        'hideReaderMenuFeedback',
      ]);

      lock.value = false;
      await tester.pump();
      expect(calls.length, 2);
      await tester.pumpWidget(const SizedBox.shrink());
      lock.dispose();
    },
  );
}
