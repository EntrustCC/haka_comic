import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/views/settings/widgets/menu_list_tile.dart';
import 'package:haka_comic/widgets/toast.dart';

class ChangePassword extends StatelessWidget {
  const ChangePassword({super.key});

  @override
  Widget build(BuildContext context) {
    return MenuListTile.withAction(
      icon: Icons.edit_outlined,
      title: '修改密码',
      onTap: () {
        showCupertinoDialog(
          context: context,
          builder: (context) => const ChangePassWordDialog(),
        );
      },
    );
  }
}

class ChangePassWordDialog extends StatefulWidget {
  const ChangePassWordDialog({super.key});

  @override
  State<ChangePassWordDialog> createState() => _ChangePassWordDialogState();
}

class _ChangePassWordDialogState extends State<ChangePassWordDialog>
    with RequestMixin {
  final controller = TextEditingController();

  late final _handler = updatePassword.useRequest(
    manual: true,
    onSuccess: (data, _) {
      Toast.show(message: '修改成功');
      context.pop();
    },
    onError: (e, _) {
      Toast.show(message: '修改失败');
    },
  );

  @override
  List<RequestHandler> registerHandler() => [_handler];

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('修改密码'),
      content: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: CupertinoTextField(
          controller: controller,
          autofocus: true,
          placeholder: '新密码',
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () {
            context.pop();
          },
          child: const Text('取消'),
        ),
        CupertinoDialogAction(
          onPressed: _handler.state.loading
              ? null
              : () {
                  // 同一帧内的连续点击也不能重复提交密码更新。
                  if (_handler.state.loading) return;
                  final password = controller.text;
                  if (password.isEmpty) {
                    Toast.show(message: '请输入新密码');
                    return;
                  }
                  _handler.run(
                    UpdatePasswordPayload(
                      newPassword: password,
                      oldPassword: AppConf.instance.password,
                    ),
                  );
                },
          child: _handler.state.loading
              ? const CupertinoActivityIndicator()
              : const Text('确定'),
        ),
      ],
    );
  }
}
