import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haka_comic/utils/common.dart' as platform;
import 'package:haka_comic/utils/native_folder_picker.dart';
import 'package:haka_comic/views/download/local_comic_importer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('haka_comic/folder_picker');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    final wasIOS = platform.isIOS;
    platform.isIOS = true;
    addTearDown(() {
      platform.isIOS = wasIOS;
      messenger.setMockMethodCallHandler(channel, null);
    });
  });

  test(
    'iOS comic import only needs the directory, not per-page metadata',
    () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'pickDirectorySnapshot');
        expect(call.arguments, {'recursive': true, 'includeFiles': false});
        return {'name': '漫画', 'localPath': '/cache/snapshot', 'files': []};
      });
      final source = await LocalComicImporter.pickSource();
      expect(source?.folderName, '漫画');
      expect(source?.directoryPath, '/cache/snapshot');
      expect(source?.cleanupPath, source?.directoryPath);
    },
  );

  test(
    'normal folder picks keep metadata and cancellation is harmless',
    () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.arguments, {'recursive': false});
        return {
          'name': '漫画',
          'localPath': '/cache/snapshot',
          'files': [
            {'name': '1.jpg', 'size': 42},
          ],
        };
      });
      final snapshot = await NativeFolderPicker.pickDirectorySnapshot(
        recursive: false,
      );
      expect(snapshot?.files.single.size, 42);
      messenger.setMockMethodCallHandler(channel, (_) async => null);
      expect(await LocalComicImporter.pickSource(), isNull);
    },
  );
}
