import 'dart:io' show File, Directory;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/database/history_helper.dart';
import 'package:haka_comic/database/images_helper.dart';
import 'package:haka_comic/database/local_favorites_helper.dart';
import 'package:haka_comic/database/read_record_helper.dart';
import 'package:haka_comic/rust/api/compress.dart';
import 'package:haka_comic/utils/common.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/widgets/toast.dart';
import 'package:haka_comic/widgets/ios/ios_grouped_section.dart';
import 'package:haka_comic/widgets/ios/ios_page_scaffold.dart';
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
    const baseDir = '/HaKa Comic';
    final url = _urlController.text.trim();
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (url.isEmpty || username.isEmpty || password.isEmpty) {
      Toast.show(message: '请填写完整信息');
      return;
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

        Toast.show(message: '下载成功');
      }

      save();
    } catch (e) {
      Log.e('WebDAV error', error: e);
      showSnackBar('发生错误: ${e.toString()}');
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  void save() {
    appConf.webdavUrl = _urlController.text.trim();
    appConf.webdavUser = _usernameController.text.trim();
    appConf.webdavPassword = _passwordController.text.trim();
  }

  @override
  Widget build(BuildContext context) {
    return IosPageScaffold(
      title: 'WebDAV',
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
            children: [
              IosGroupedSection(
                hasLeading: false,
                dividerIndent: 16,
                children: [
                  _WebDAVField(
                    label: 'URL',
                    placeholder: 'https://example.com/webdav',
                    controller: _urlController,
                    onChanged: save,
                  ),
                  _WebDAVField(
                    label: '用户名',
                    controller: _usernameController,
                    onChanged: save,
                  ),
                  _WebDAVField(
                    label: '密码',
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    onChanged: save,
                    suffix: CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(44, 44),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      child: Icon(
                        _obscurePassword
                            ? CupertinoIcons.eye_slash
                            : CupertinoIcons.eye,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              CupertinoSlidingSegmentedControl<ActionType>(
                groupValue: _actionType,
                onValueChanged: (value) {
                  if (value != null) {
                    setState(() => _actionType = value);
                  }
                },
                children: const {
                  ActionType.upload: Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('上传'),
                  ),
                  ActionType.download: Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('下载'),
                  ),
                },
              ),
              const SizedBox(height: 16),
              CupertinoButton.filled(
                minimumSize: const Size.fromHeight(44),
                onPressed: _loading ? null : connectWebDAV,
                child: _loading
                    ? const CupertinoActivityIndicator()
                    : const Text('继续'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WebDAVField extends StatelessWidget {
  const _WebDAVField({
    required this.label,
    required this.controller,
    required this.onChanged,
    this.placeholder,
    this.obscureText = false,
    this.suffix,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback onChanged;
  final String? placeholder;
  final bool obscureText;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 66,
            child: Text(label, style: const TextStyle(fontSize: 17)),
          ),
          Expanded(
            child: CupertinoTextField(
              controller: controller,
              obscureText: obscureText,
              placeholder: placeholder,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              decoration: const BoxDecoration(),
              textAlign: TextAlign.end,
              onChanged: (_) => onChanged(),
            ),
          ),
          ?suffix,
        ],
      ),
    );
  }
}
