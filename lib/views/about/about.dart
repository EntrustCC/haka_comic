import 'dart:async';
import 'dart:io';

import 'package:cc_comic/widgets/ios/ios_settings_page.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActivityIndicator,
        CupertinoAlertDialog,
        CupertinoDialogAction,
        CupertinoIcons,
        CupertinoSwitch,
        showCupertinoDialog;
import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/config/project.dart';
import 'package:cc_comic/config/setup_config.dart';
import 'package:cc_comic/network/app_update.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/log.dart';
import 'package:cc_comic/widgets/ios/ios_grouped_section.dart';
import 'package:cc_comic/widgets/ios/ios_list_tile.dart';
import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:version/version.dart';

typedef OpenLink = Future<bool> Function(Uri uri);

Future<void> _open(BuildContext context, Uri uri, OpenLink open) async {
  try {
    if (await open(uri)) return;
  } catch (error) {
    Log.e('Open project link', error: error);
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('无法打开链接，请稍后再试')));
  }
}

class About extends StatefulWidget {
  const About({
    super.key,
    this.check = checkForUpdate,
    this.open = launchUrl,
    this.nativeBuilder,
  });
  @visibleForTesting
  final NativeSettingBuilder? nativeBuilder;
  final Future<Version?> Function() check;
  final OpenLink open;

  @override
  State<About> createState() => _AboutState();
}

class _AboutState extends State<About> {
  bool _checking = false;
  String? _status;

  Future<void> _check() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _status = null;
    });
    final Version? latest;
    try {
      latest = await widget.check();
    } catch (error) {
      Log.e('Check app version', error: error);
      if (mounted) {
        setState(() {
          _checking = false;
          _status = '检查失败，点按重试';
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _checking = false;
      _status = latest == null ? '当前已是最新版本' : '发现新版本 $latest';
    });
    if (latest != null) {
      await showUpdateDialog(context, latest, open: widget.open);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (Platform.isIOS || widget.nativeBuilder != null) {
      return IosSettingsPage(
        nativeBuilder: widget.nativeBuilder,
        state: {
          'page': 'about',
          'title': '关于',
          'version': SetupConf.appVersion.toString(),
          'repository': Project.repository,
          'automatic': AppConf().checkUpdate,
          'checking': _checking,
          'status': _status,
        },
        select: (id, value) {
          switch (id) {
            case 'automatic' when value is bool:
              setState(() => AppConf().checkUpdate = value);
            case 'check':
              unawaited(_check());
            case 'repository':
              unawaited(_open(context, Project.home, widget.open));
            case 'builds':
              unawaited(_open(context, Project.iosBuilds, widget.open));
          }
        },
      );
    }
    final colors = Theme.of(context).colorScheme;
    return IosPageScaffold(
      title: '关于',
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
              children: [
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/icons/ios/AppIcon.png',
                      width: 88,
                      height: 88,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'CC Comic',
                  textAlign: TextAlign.center,
                  style: AppTheme.title.copyWith(
                    fontSize: 24,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '版本 ${SetupConf.appVersion}',
                  textAlign: TextAlign.center,
                  style: AppTheme.subhead.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 28),
                IosGroupedSection(
                  header: '更新',
                  headerStyle: AppTheme.title,
                  cornerRadius: 20,
                  children: [
                    MergeSemantics(
                      child: IosListTile(
                        title: '启动时检查更新',
                        leading: CupertinoIcons.bell,
                        trailing: CupertinoSwitch(
                          value: AppConf().checkUpdate,
                          onChanged: (value) =>
                              setState(() => AppConf().checkUpdate = value),
                        ),
                      ),
                    ),
                    IosListTile(
                      title: '检查更新',
                      subtitle: _checking ? '正在检查…' : _status,
                      leading: CupertinoIcons.arrow_clockwise,
                      trailing: _checking
                          ? const CupertinoActivityIndicator()
                          : null,
                      showChevron: false,
                      onTap: _checking ? null : _check,
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.sectionGap),
                IosGroupedSection(
                  header: '项目',
                  headerStyle: AppTheme.title,
                  cornerRadius: 20,
                  footer: '基于 HaKa Comic 开发，遵循 GPL-3.0 协议。',
                  children: [
                    IosListTile(
                      title: 'GitHub 仓库',
                      subtitle: Project.repository,
                      leading: CupertinoIcons.link,
                      trailing: Icon(
                        CupertinoIcons.arrow_up_right,
                        size: 17,
                        color: colors.onSurfaceVariant,
                      ),
                      onTap: () => _open(context, Project.home, widget.open),
                    ),
                    IosListTile(
                      title: 'iOS 构建记录',
                      subtitle: '在 GitHub Actions 查看未签名 IPA',
                      leading: CupertinoIcons.arrow_down_circle,
                      trailing: Icon(
                        CupertinoIcons.arrow_up_right,
                        size: 17,
                        color: colors.onSurfaceVariant,
                      ),
                      onTap: () =>
                          _open(context, Project.iosBuilds, widget.open),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showUpdateDialog(
  BuildContext context,
  Version version, {
  OpenLink open = launchUrl,
}) async {
  final viewBuild = await showCupertinoDialog<bool>(
    context: context,
    builder: (dialog) => CupertinoAlertDialog(
      title: const Text('发现新版本'),
      content: Text('仓库已更新至 $version。可在 GitHub Actions 查看 IPA 构建进度和下载记录。'),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('稍后'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('查看构建'),
        ),
      ],
    ),
  );
  if (viewBuild == true && context.mounted) {
    await _open(context, Project.iosBuilds, open);
  }
}
