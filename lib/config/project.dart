import 'package:version/version.dart';
import 'package:yaml/yaml.dart';

abstract final class Project {
  static const repository = 'EntrustCC/haka_comic';
  static final home = Uri.https('github.com', '/$repository');
  static final iosBuilds = Uri.https(
    'github.com',
    '/$repository/actions/workflows/ios.yml',
  );
  static final manifest = Uri.https(
    'raw.githubusercontent.com',
    '/$repository/main/pubspec.yaml',
  );

  static Version versionFromManifest(String source) {
    final manifest = loadYaml(source);
    if (manifest is! YamlMap || manifest['version'] is! String) {
      throw const FormatException('缺少版本信息');
    }
    return Version.parse((manifest['version'] as String).trim());
  }

  // Version.compareTo 遵循 SemVer，忽略 + 后的构建号。iOS 同版本的包也需要比较构建号。
  static bool isNewer(Version candidate, Version installed) {
    final order = candidate.compareTo(installed);
    if (order != 0) return order > 0;
    return (int.tryParse(candidate.build) ?? 0) >
        (int.tryParse(installed.build) ?? 0);
  }
}
