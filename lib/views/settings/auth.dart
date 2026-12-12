import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoSwitch, CupertinoIcons;
import 'package:haka_comic/widgets/ios/ios_list_tile.dart';

class Auth extends StatefulWidget {
  const Auth({super.key});

  @override
  State<Auth> createState() => _AuthState();
}

class _AuthState extends State<Auth> {
  bool _needAuth = AppConf().needAuth;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: IosListTile(
        title: '身份验证',
        leading: CupertinoIcons.lock_shield,
        subtitle: '打开应用时验证身份',
        trailing: CupertinoSwitch(
          value: _needAuth,
          onChanged: (value) {
            setState(() => _needAuth = value);
            AppConf().needAuth = value;
          },
        ),
      ),
    );
  }
}
