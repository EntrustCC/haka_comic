import 'dart:async';

import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/views/reader/providers/reader_provider.dart';
import 'package:cc_comic/views/reader/state/comic_state.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const nativeUi = MethodChannel('cc_comic/ios_ui');
  const volumePlugin = MethodChannel('com.volume_button_override/channel');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final pluginCalls = <String>[];
  var capabilityChecks = 0;

  setUp(() {
    pluginCalls.clear();
    capabilityChecks = 0;
    messenger.setMockMethodCallHandler(volumePlugin, (call) async {
      pluginCalls.add(call.method);
      return true;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(nativeUi, null);
    messenger.setMockMethodCallHandler(volumePlugin, null);
  });

  void mockCapability(Future<bool> Function() answer) {
    messenger.setMockMethodCallHandler(nativeUi, (call) async {
      expect(call.method, 'supportsHardwareVolumePaging');
      capabilityChecks++;
      return answer();
    });
  }

  Future<ReaderProvider> reader(WidgetTester tester) async {
    final chapter = Chapter(
      uid: 'chapter',
      id: 'chapter',
      title: 'Fixture',
      order: 1,
      updated_at: '',
    );
    final provider = ReaderProvider(
      state: ComicState(
        id: 'fixture',
        title: 'Fixture',
        chapters: [chapter],
        chapter: chapter,
        pageNo: 0,
      ),
      fetchImages: (_) => Completer<List<ImageBase>>().future,
      saveReadRecord: (_) async {},
    );
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          provider.initPreloadController(context);
          return const SizedBox();
        },
      ),
    );
    return provider;
  }

  Future<bool> start(ReaderProvider reader) =>
      reader.volumeController.startListening(
        volumeUpAction: reader.volumeUpAction,
        volumeDownAction: reader.volumeDownAction,
      );

  void volumeTest(
    String name,
    WidgetTesterCallback callback, {
    TargetPlatform platform = TargetPlatform.iOS,
  }) => testWidgets(name, callback, variant: TargetPlatformVariant({platform}));

  volumeTest(
    'iOS Simulator skips simulated controls even on settings re-enable',
    (tester) async {
      mockCapability(() async => false);
      final provider = await reader(tester);
      try {
        expect(await start(provider), isFalse);
        expect(await provider.volumeController.stopListening(), isTrue);
        expect(await start(provider), isFalse);
        expect(capabilityChecks, greaterThan(0));
        expect(pluginCalls, isEmpty);
      } finally {
        provider.dispose();
      }
    },
  );

  volumeTest('physical iPhone keeps the existing volume listener', (
    tester,
  ) async {
    mockCapability(() async => true);
    final provider = await reader(tester);
    try {
      expect(await start(provider), isTrue);
      expect(await provider.volumeController.stopListening(), isTrue);
      expect(pluginCalls, ['startListening', 'stopListening']);
      expect(capabilityChecks, 1);
    } finally {
      provider.dispose();
    }
  });

  volumeTest('Android keeps volume paging without an iOS capability call', (
    tester,
  ) async {
    final provider = await reader(tester);
    try {
      expect(await start(provider), isTrue);
      expect(await provider.volumeController.stopListening(), isTrue);
      expect(pluginCalls, ['startListening', 'stopListening']);
      expect(capabilityChecks, 0);
    } finally {
      provider.dispose();
    }
  }, platform: TargetPlatform.android);

  volumeTest('closing the reader while probing never creates a late listener', (
    tester,
  ) async {
    final waiting = Completer<bool>();
    final requested = Completer<void>();
    mockCapability(() {
      requested.complete();
      return waiting.future;
    });
    final provider = await reader(tester);
    await tester.runAsync(() async {
      final started = start(provider);
      var closed = false;
      try {
        await requested.future.timeout(const Duration(seconds: 2));
        provider.dispose();
        closed = true;
        waiting.complete(true);
        expect(await started, isFalse);
        expect(pluginCalls, isEmpty);
      } finally {
        if (!closed) provider.dispose();
        if (!waiting.isCompleted) waiting.complete(false);
      }
    });
  });
}
