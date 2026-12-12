import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActivityIndicator,
        CupertinoAlertDialog,
        CupertinoDialogAction,
        CupertinoIcons,
        CupertinoTextField,
        showCupertinoDialog;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/views/settings/widgets/menu_list_tile.dart';
import 'package:haka_comic/widgets/toast.dart';

class ChangePassword extends StatelessWidget {
  const ChangePassword({super.key});

  @override
  Widget build(BuildContext context) {
    return MenuListTile.withAction(
      icon: CupertinoIcons.lock,
      title: '修改密码',
      onTap: () => showCupertinoDialog<void>(
        context: context,
        builder: (_) => const ChangePassWordDialog(),
      ),
    );
  }
}

class ChangePassWordDialog extends StatefulWidget {
  const ChangePassWordDialog({super.key});

  @override
  State<ChangePassWordDialog> createState() => _ChangePassWordDialogState();
}

class _ChangePassWordDialogState extends State<ChangePassWordDialog> {
  final _controller = TextEditingController();
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final password = _controller.text;
    if (_saving || password.isEmpty) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await updatePassword(
        UpdatePasswordPayload(
          newPassword: password,
          oldPassword: AppConf.instance.password,
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
      return;
    }
    if (!mounted) return;
    Navigator.pop(context);
    Toast.show(message: '修改成功');
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('修改密码'),
      content: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoTextField(
              controller: _controller,
              autofocus: true,
              placeholder: '新密码',
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              readOnly: _saving,
              autofillHints: const [AutofillHints.newPassword],
              onSubmitted: (_) => _submit(),
            ),
            if (_failed)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('修改失败，请重试'),
              ),
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        ValueListenableBuilder(
          valueListenable: _controller,
          builder: (_, value, _) => CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: _saving || value.text.isEmpty ? null : _submit,
            child: _saving
                ? const CupertinoActivityIndicator()
                : const Text('确定'),
          ),
        ),
      ],
    );
  }
}
