import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/network/utils.dart';
import 'package:haka_comic/views/settings/widgets/menu_list_tile.dart';

class ChangeImageQuality extends StatefulWidget {
  const ChangeImageQuality({super.key});

  @override
  State<ChangeImageQuality> createState() => _ChangeImageQualityState();
}

class _ChangeImageQualityState extends State<ChangeImageQuality> {
  @override
  Widget build(BuildContext context) {
    return MenuListTile<ImageQuality>.withValue(
      icon: CupertinoIcons.photo,
      title: '图片质量',
      current: AppConf().imageQuality,
      options: {
        for (final quality in ImageQuality.values) quality: quality.displayName,
      },
      onSelected: (value) => setState(() => AppConf().imageQuality = value),
    );
  }
}
