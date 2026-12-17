import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActivityIndicator,
        CupertinoAlertDialog,
        CupertinoDialogAction,
        CupertinoIcons,
        CupertinoTextField,
        showCupertinoDialog;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show TextInput;
import 'package:cc_comic/network/http.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/views/settings/widgets/menu_list_tile.dart';
import 'package:cc_comic/widgets/toast.dart';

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
  final _current = TextEditingController();
  final _controller = TextEditingController();
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _current.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final password = _controller.text;
    if (_saving || _current.text.isEmpty || password.isEmpty) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await updatePassword(
        UpdatePasswordPayload(
          newPassword: password,
          oldPassword: _current.text,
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
    TextInput.finishAutofillContext();
    Navigator.pop(context);
    Toast.show(message: '修改成功');
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('修改密码'),
      content: AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CupertinoTextField(
                controller: _current,
                autofocus: true,
                placeholder: '当前密码',
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                readOnly: _saving,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: _controller,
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
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        ListenableBuilder(
          listenable: Listenable.merge([_current, _controller]),
          builder: (_, _) => CupertinoDialogAction(
            isDefaultAction: true,
            onPressed:
                _saving || _current.text.isEmpty || _controller.text.isEmpty
                ? null
                : _submit,
            child: _saving
                ? const CupertinoActivityIndicator()
                : const Text('确定'),
          ),
        ),
      ],
    );
  }
}
