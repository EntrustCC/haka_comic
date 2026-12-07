import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/router/app_router.dart';
import 'package:haka_comic/views/settings/widgets/menu_list_tile.dart';
import 'package:haka_comic/widgets/ios/ios_dialogs.dart';

class Logout extends StatefulWidget {
  const Logout({super.key});

  @override
  State<Logout> createState() => _LogoutState();
}

class _LogoutState extends State<Logout> {
  @override
  Widget build(BuildContext context) {
    return MenuListTile.withAction(
      icon: Icons.logout_outlined,
      title: '退出登录',
      destructive: true,
      onTap: () async {
        final result = await IosDialogs.confirm(
          context,
          title: '退出登录',
          message: '确定要退出登录吗？',
          confirmLabel: '退出登录',
          destructive: true,
        );
        if (result) {
          logout();
        }
      },
    );
  }
}
