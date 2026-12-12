import 'package:flutter/services.dart';
import 'package:haka_comic/config/project.dart';
import 'package:version/version.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
// 全局导航键
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class SetupConf {
  static late String dataPath;
  static late Version appVersion;

  static Future<void> initialize() async {
    await initPath();
    appVersion = Project.versionFromManifest(
      await rootBundle.loadString('pubspec.yaml'),
    );
  }

  static Future<void> initPath() async {
    final dir = await getApplicationSupportDirectory();
    dataPath = dir.path;
  }
}
