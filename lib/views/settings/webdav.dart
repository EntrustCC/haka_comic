import 'dart:io' show File, Directory;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/database/history_helper.dart';
import 'package:cc_comic/database/images_helper.dart';
import 'package:cc_comic/database/local_favorites_helper.dart';
import 'package:cc_comic/database/read_record_helper.dart';
import 'package:cc_comic/rust/api/compress.dart';
import 'package:cc_comic/utils/common.dart';
import 'package:cc_comic/utils/log.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActivityIndicator, CupertinoButton, CupertinoIcons;
import 'package:cc_comic/views/settings/widgets/menu_list_tile.dart';
import 'package:cc_comic/widgets/ios/ios_grouped_section.dart';
import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:cc_comic/widgets/ios/confirm_action.dart';
import 'package:cc_comic/widgets/toast.dart';
import 'package:path_provider/path_provider.dart';
import 'package:webdav_client/webdav_client.dart' hide File;
import 'package:path/path.dart' as p;

enum ActionType { upload, download }

class WebDAV extends StatefulWidget {
  const WebDAV({super.key});

  @override
  State<WebDAV> createState() => _WebDAVState();
}

class _WebDAVState extends State<WebDAV> {
  final appConf = AppConf();
  late final _urlController = TextEditingController()..text = appConf.webdavUrl;
  late final _usernameController = TextEditingController()
    ..text = appConf.webdavUser;
  late final _passwordController = TextEditingController()
    ..text = appConf.webdavPassword;
  ActionType _actionType = ActionType.upload;
  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _urlController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();

    super.dispose();
  }

  void connectWebDAV() async {
    if (_loading) return;
    const baseDir = '/HaKa Comic';
    final url = _urlController.text.trim();
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (url.isEmpty || username.isEmpty || password.isEmpty) {
      Toast.show(message: '请填写完整信息');
      return;
    }

    if (_actionType == ActionType.download) {
      final confirmed = await confirmAction(
        context,
        title: '用云端备份覆盖本地阅读记录和收藏夹？',
        action: '恢复备份',
      );
      if (!mounted || confirmed != true) return;
    }
    final client = newClient(
      url,
      user: username,
      password: password,
      debug: kDebugMode,
    )..setHeaders({"Content-Type": "application/octet-stream"});

    setState(() {
      _loading = true;
    });

    try {
      final tempDir = await getTemporaryDirectory();
      final list = await client.readDir('/');
      if (_actionType == ActionType.upload) {
        await Future.wait([
          ImagesHelper().backup(),
          HistoryHelper().backup(),
          ReadRecordHelper().backup(),
          LocalFavoritesHelper().backup(),
        ]);

        final backupDir = Directory(p.join(tempDir.path, 'backup'));

        final zipFile = File(p.join(tempDir.path, 'backup.zip'));

        await compress(
          sourceFolderPath: backupDir.path,
          outputZipPath: zipFile.path,
          compressionMethod: CompressionMethod.deflated,
        );

        await client.writeFromFile(zipFile.path, '$baseDir/backup.zip');

        if (await zipFile.exists()) {
          await zipFile.delete();
        }

        Toast.show(message: '上传成功');
      } else if (_actionType == ActionType.download) {
        if (!list.any((item) => item.name == 'HaKa Comic')) {
          Toast.show(message: '远程目录不存在');
          return;
        }

        final restoreDir = Directory(p.join(tempDir.path, 'restore'));

        await client.read2File(
          '$baseDir/backup.zip',
          p.join(restoreDir.path, 'backup.zip'),
        );

        await decompress(
          sourceZipPath: p.join(restoreDir.path, 'backup.zip'),
          outputFolderPath: restoreDir.path,
        );

        final imagesDB = File(p.join(restoreDir.path, ImagesHelper().dbName));
        final historyDB = File(p.join(restoreDir.path, HistoryHelper().dbName));
        final readRecordDB = File(
          p.join(restoreDir.path, ReadRecordHelper().dbName),
        );
        final localFavoritesDB = File(
          p.join(restoreDir.path, LocalFavoritesHelper().dbName),
        );

        await Future.wait([
          ImagesHelper().restore(imagesDB),
          HistoryHelper().restore(historyDB),
          ReadRecordHelper().restore(readRecordDB),
          LocalFavoritesHelper().restore(localFavoritesDB),
        ]);

        Toast.show(message: '备份已恢复');
      }

      if (mounted) save();
    } catch (e) {
      Log.e('WebDAV error', error: e);
      showSnackBar('发生错误: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void save() {
    appConf.webdavUrl = _urlController.text.trim();
    appConf.webdavUser = _usernameController.text.trim();
    appConf.webdavPassword = _passwordController.text.trim();
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    bool password = false,
    bool url = false,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
      child: TextFormField(
        controller: controller,
        enabled: !_loading,
        autocorrect: false,
        enableSuggestions: false,
        keyboardType: url ? TextInputType.url : TextInputType.text,
        textInputAction: password ? TextInputAction.done : TextInputAction.next,
        obscureText: password && _obscurePassword,
        onChanged: (_) => save(),
        decoration: InputDecoration(
          border: InputBorder.none,
          labelText: label,
          hintText: url ? 'https://example.com/webdav' : null,
          suffixIcon: !password
              ? null
              : IconButton(
                  tooltip: _obscurePassword ? '显示密码' : '隐藏密码',
                  icon: Icon(
                    _obscurePassword
                        ? CupertinoIcons.eye
                        : CupertinoIcons.eye_slash,
                    size: 21,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final upload = _actionType == ActionType.upload;
    return IosPageScaffold(
      title: 'WebDAV 备份',
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                IosGroupedSection(
                  header: '服务器',
                  cornerRadius: 20,
                  hasLeading: false,
                  children: [
                    _field('服务器地址', _urlController, url: true),
                    _field('用户名', _usernameController),
                    _field('密码', _passwordController, password: true),
                  ],
                ),
                const SizedBox(height: 26),
                IosGroupedSection(
                  header: '备份操作',
                  cornerRadius: 20,
                  footer: upload
                      ? '将浏览历史、阅读进度、本地收藏夹和图片尺寸信息备份到服务器。'
                      : '恢复备份会替换本地浏览历史、阅读进度、本地收藏夹和图片尺寸信息。',
                  children: [
                    AbsorbPointer(
                      absorbing: _loading,
                      child: MenuListTile<ActionType>.withValue(
                        title: '操作',
                        icon: CupertinoIcons.cloud,
                        current: _actionType,
                        options: const {
                          ActionType.upload: '上传备份',
                          ActionType.download: '恢复备份',
                        },
                        onSelected: (value) =>
                            setState(() => _actionType = value),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                CupertinoButton.filled(
                  minimumSize: const Size.fromHeight(44),
                  onPressed: _loading ? null : connectWebDAV,
                  child: _loading
                      ? const CupertinoActivityIndicator()
                      : Text(upload ? '上传备份' : '恢复备份'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
