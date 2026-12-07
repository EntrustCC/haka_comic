import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/widgets/ios/ios_list_tile.dart';
import 'package:haka_comic/widgets/ios/ios_dialogs.dart';

class Auth extends StatefulWidget {
  const Auth({super.key});

  @override
  State<Auth> createState() => _AuthState();
}

class _AuthState extends State<Auth> {
  bool _needAuth = AppConf().needAuth;

  @override
  Widget build(BuildContext context) {
    return IosListTile(
      title: '身份验证',
      leading: Icons.security_outlined,
      subtitle: '开启后需要验证才能访问应用',
      showChevron: false,
      minHeight: 60,
      trailing: CupertinoSwitch(value: _needAuth, onChanged: _confirmAndSet),
    );
  }

  Future<void> _confirmAndSet(bool enabled) async {
    final confirmed = await IosDialogs.confirm(
      context,
      title: enabled ? '开启身份验证' : '关闭身份验证',
      message: enabled ? '开启后，访问应用时需要先通过身份验证。' : '关闭后，访问应用时将不再需要身份验证。',
      confirmLabel: enabled ? '开启' : '关闭',
      destructive: !enabled,
    );
    if (!confirmed || !mounted) return;
    setState(() => _needAuth = enabled);
    AppConf().needAuth = enabled;
  }
}
