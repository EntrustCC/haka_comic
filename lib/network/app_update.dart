import 'package:dio/dio.dart';
import 'package:haka_comic/config/project.dart';
import 'package:haka_comic/config/setup_config.dart';
import 'package:version/version.dart';

/// 主分支版本只表示代码更新，IPA 构建状态需在 Actions 确认。
Future<Version?> checkForUpdate() async {
  final client = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 10),
      responseType: ResponseType.plain,
    ),
  );
  try {
    final response = await client.getUri<String>(Project.manifest);
    final latest = Project.versionFromManifest(response.data ?? '');
    return Project.isNewer(latest, SetupConf.appVersion) ? latest : null;
  } finally {
    client.close();
  }
}
