import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/router/app_router.dart';
import 'package:cc_comic/widgets/ios/confirm_action.dart';
import 'package:cc_comic/widgets/ios/ios_list_tile.dart';

class Logout extends StatefulWidget {
  const Logout({super.key, this.rowBuilder});

  final Widget Function(BuildContext, VoidCallback)? rowBuilder;

  @override
  State<Logout> createState() => _LogoutState();
}

class _LogoutState extends State<Logout> {
  bool _confirming = false;

  Future<void> _confirmLogout() async {
    if (_confirming) return;
    _confirming = true;
    final revision = AppConf.instance.sessionRevision;
    try {
      final confirmed = await confirmAction(
        context,
        title: '退出当前账号？',
        action: '退出登录',
      );
      if (!confirmed || !mounted) return;
      final router = GoRouter.maybeOf(context);
      if (ModalRoute.of(context)?.isCurrent == false) return;
      logout(expectedRevision: revision, router: router);
    } on PlatformException {
      // 系统弹窗被中断或正在展示：不执行未确认的退出。
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(const SnackBar(content: Text('暂时无法确认退出，请稍后重试')));
      }
    } finally {
      _confirming = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.rowBuilder?.call(context, _confirmLogout) ??
        IosListTile(
          leading: CupertinoIcons.square_arrow_right,
          title: '退出登录',
          destructive: true,
          showChevron: false,
          onTap: _confirmLogout,
        );
  }
}
