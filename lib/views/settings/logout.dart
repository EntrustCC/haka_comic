import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/router/app_router.dart';
import 'package:haka_comic/widgets/ios/confirm_action.dart';
import 'package:haka_comic/widgets/ios/ios_list_tile.dart';

class Logout extends StatelessWidget {
  const Logout({super.key});

  @override
  Widget build(BuildContext context) {
    return IosListTile(
      leading: CupertinoIcons.square_arrow_right,
      title: '退出登录',
      destructive: true,
      showChevron: false,
      onTap: () async {
        if (await confirmAction(context, title: '退出当前账号？', action: '退出登录') ==
            true) {
          logout();
        }
      },
    );
  }
}
