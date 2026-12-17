import 'dart:convert';
import 'dart:io';

import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/network/http.dart';
import 'package:cc_comic/providers/user_provider.dart';
import 'package:cc_comic/utils/request/request.dart';
import 'package:cc_comic/views/mine/ios_profile_editor.dart';
import 'package:cc_comic/widgets/ios/ios_grouped_section.dart';
import 'package:cc_comic/widgets/ios/ios_list_tile.dart';
import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:cc_comic/widgets/toast.dart';
import 'package:cc_comic/widgets/ui_avatar.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:file_picker/file_picker.dart';

class Editor extends StatefulWidget {
  const Editor({super.key});

  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late final _avatarUpdate = updateAvatar.useRequest(manual: true);
  late final _sloganUpdate = updateProfile.useRequest(manual: true);
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !AppConf().isLogged) return;
      final handler = context.userReader.userHandler;
      if (handler.state.idle) handler.run();
    });
  }

  ProfileEditorSnapshot _snapshot(UserProvider provider) =>
      ProfileEditorSnapshot(
        signedIn: AppConf().isLogged,
        profile: provider.userHandler.state,
        busy: _busy,
      );

  bool _isCurrentSession(int revision) =>
      mounted && AppConf().isLogged && AppConf().sessionRevision == revision;

  Future<void> _act(ProfileEditorAction action) async {
    final provider = context.userReader;
    final snapshot = _snapshot(provider);
    if (!snapshot.accepts(action)) return;
    if (action == ProfileEditorAction.retry) {
      await provider.userHandler.run();
      return;
    }

    setState(() => _busy = true);
    final revision = AppConf().sessionRevision;
    bool changed = false;
    try {
      changed = switch (action) {
        ProfileEditorAction.editAvatar => await _pickAvatar(revision),
        ProfileEditorAction.editSlogan => await _editSlogan(
          snapshot.user!.slogan,
          revision,
        ),
        ProfileEditorAction.retry => false,
      };
      if (changed && _isCurrentSession(revision)) {
        await provider.userHandler.run();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _pickAvatar(int revision) async {
    try {
      final picked = await FilePicker.pickFile(type: FileType.image);
      if (picked == null || !_isCurrentSession(revision)) return false;
      final size = await picked.length();
      if (!_isCurrentSession(revision)) return false;
      if (size == null) {
        Toast.show(message: '文件读取失败');
        return false;
      }
      if (size > 5 * 1024 * 1024) {
        Toast.show(message: '图片不能大于5MB');
        return false;
      }
      final bytes = await picked.readAsBytes();
      if (!_isCurrentSession(revision)) return false;
      await _avatarUpdate.run(base64Encode(bytes));
      if (!_isCurrentSession(revision)) return false;
      final success = !_avatarUpdate.state.hasError;
      Toast.show(message: success ? '头像更新成功' : '头像更新失败');
      return success;
    } catch (_) {
      if (_isCurrentSession(revision)) Toast.show(message: '选择图片失败');
      return false;
    }
  }

  Future<bool> _editSlogan(String original, int revision) async {
    final slogan = await Navigator.of(context).push<String>(
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) => _SloganEditor(initialValue: original),
      ),
    );
    if (slogan == null ||
        slogan.isEmpty ||
        slogan == original ||
        !_isCurrentSession(revision)) {
      return false;
    }
    await _sloganUpdate.run(slogan);
    if (!_isCurrentSession(revision)) return false;
    final success = !_sloganUpdate.state.hasError;
    Toast.show(message: success ? '自我介绍更新成功' : '自我介绍更新失败');
    return success;
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot(context.userWatcher);
    return IosPageScaffold(
      title: '编辑资料',
      body: Platform.isIOS
          ? IosProfileEditor(snapshot: snapshot, onAction: _act)
          : _FallbackEditor(snapshot: snapshot, onAction: _act),
    );
  }
}

class _SloganEditor extends StatefulWidget {
  const _SloganEditor({required this.initialValue});

  final String initialValue;

  @override
  State<_SloganEditor> createState() => _SloganEditorState();
}

class _SloganEditorState extends State<_SloganEditor> {
  late final _text = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final background = CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    );
    final card = CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
      context,
    );
    return CupertinoPageScaffold(
      backgroundColor: background,
      navigationBar: CupertinoNavigationBar(
        automaticallyImplyLeading: false,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        middle: const Text('自我介绍'),
        trailing: ValueListenableBuilder(
          valueListenable: _text,
          builder: (context, value, _) => CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed:
                value.text.trim().isEmpty || value.text == widget.initialValue
                ? null
                : () => Navigator.pop(context, value.text),
            child: const Text('保存'),
          ),
        ),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: CupertinoTextField(
            controller: _text,
            placeholder: '填写自我介绍',
            autofocus: true,
            minLines: 4,
            maxLines: 8,
            keyboardType: TextInputType.multiline,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
}

class _FallbackEditor extends StatelessWidget {
  const _FallbackEditor({required this.snapshot, required this.onAction});

  final ProfileEditorSnapshot snapshot;
  final Future<void> Function(ProfileEditorAction) onAction;

  VoidCallback? _tap(ProfileEditorAction action) =>
      snapshot.accepts(action) ? () => onAction(action) : null;

  @override
  Widget build(BuildContext context) {
    final user = snapshot.user;
    if (user == null) {
      return Center(
        child: switch (snapshot.status) {
          'failed' => CupertinoButton(
            onPressed: _tap(ProfileEditorAction.retry),
            child: const Text('暂时无法加载资料，轻点重试'),
          ),
          'guest' => const Text('请登录后查看个人资料'),
          _ => const CupertinoActivityIndicator(),
        },
      );
    }

    final fields = snapshot.fields;
    final slogan = fields.last;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        IosGroupedSection(
          hasLeading: false,
          children: [
            IosListTile(
              title: user.name.trim().isEmpty ? '个人头像' : user.name,
              subtitle: snapshot.busy ? '处理中…' : '更换头像',
              trailing: UiAvatar(size: 60, source: user.avatar),
              onTap: _tap(ProfileEditorAction.editAvatar),
              minHeight: 76,
            ),
          ],
        ),
        const SizedBox(height: 20),
        IosGroupedSection(
          header: '账号资料',
          hasLeading: false,
          children: [
            for (final field in fields.where((field) => field.action == null))
              IosListTile(
                title: field.title,
                value: field.value,
                showChevron: false,
              ),
          ],
        ),
        const SizedBox(height: 20),
        IosGroupedSection(
          header: '个人简介',
          hasLeading: false,
          children: [
            IosListTile(
              title: slogan.title,
              subtitle: slogan.value,
              onTap: _tap(ProfileEditorAction.editSlogan),
              showChevron: !snapshot.busy,
            ),
          ],
        ),
      ],
    );
  }
}
