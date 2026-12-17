import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cc_comic/config/project.dart';
import 'package:cc_comic/config/setup_config.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/views/about/about.dart';
import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:version/version.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SetupConf.appVersion = Project.versionFromManifest(
      await rootBundle.loadString('pubspec.yaml'),
    );
  });

  test('only the fork is queried for app updates', () {
    expect(
      Project.manifest.toString(),
      'https://raw.githubusercontent.com/EntrustCC/haka_comic/main/pubspec.yaml',
    );
    expect(Project.home.toString(), 'https://github.com/EntrustCC/haka_comic');
    expect(
      Project.iosBuilds.toString(),
      'https://github.com/EntrustCC/haka_comic/actions/workflows/ios.yml',
    );
  });

  test('the app compares numeric builds after semantic versions', () {
    final local = Version.parse('1.2.8+9');
    for (final v in ['1.2.8+10', '1.2.9+1']) {
      expect(Project.isNewer(Version.parse(v), local), isTrue);
    }
    for (final v in ['1.2.7+999', '1.2.8+9', '1.2.8+8', '1.2.8']) {
      expect(Project.isNewer(Version.parse(v), local), isFalse);
    }
    expect(
      () => Project.versionFromManifest('name: cc'),
      throwsFormatException,
    );
    expect(
      () => Project.versionFromManifest('version: bad'),
      throwsFormatException,
    );
  });

  testWidgets(
    'manual check opens the build workflow and prevents repeat requests',
    (tester) async {
      final links = <Uri>[];
      final pending = Completer<Version?>();
      var checks = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.material(Brightness.dark),
          home: About(
            check: () {
              checks++;
              return pending.future;
            },
            open: (uri) async {
              links.add(uri);
              return true;
            },
          ),
        ),
      );
      expect(find.byType(IosPageScaffold), findsOneWidget);
      expect(find.text('版本 ${SetupConf.appVersion}'), findsOneWidget);
      await tester.tap(find.text('GitHub 仓库'));
      await tester.tap(find.text('检查更新'));
      await tester.tap(find.text('检查更新'));
      await tester.pump();
      expect(checks, 1);
      expect(find.text('正在检查…'), findsOneWidget);
      pending.complete(Version.parse('2.0.0+1'));
      await tester.pumpAndSettle();
      expect(find.text('正在检查…'), findsNothing);
      await tester.tap(find.text('查看构建'));
      await tester.pumpAndSettle();
      expect(links, [Project.home, Project.iosBuilds]);
      expect(find.text('查看构建'), findsNothing);
    },
  );

  testWidgets(
    'network errors are retryable and do not claim the installed version is current',
    (tester) async {
      var tries = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: About(
            check: () async {
              if (++tries == 1) throw const FormatException('offline');
              return null;
            },
          ),
        ),
      );
      await tester.tap(find.text('检查更新'));
      await tester.pumpAndSettle();
      expect(find.text('检查失败，点按重试'), findsOneWidget);
      await tester.tap(find.text('检查更新'));
      await tester.pumpAndSettle();
      expect(find.text('当前已是最新版本'), findsOneWidget);
    },
  );
}
