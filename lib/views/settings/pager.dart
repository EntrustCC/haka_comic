import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/views/settings/widgets/menu_list_tile.dart';

class Pager extends StatefulWidget {
  const Pager({super.key});

  @override
  State<Pager> createState() => _PagerState();
}

class _PagerState extends State<Pager> {
  @override
  Widget build(BuildContext context) {
    return MenuListTile<bool>.withValue(
      icon: CupertinoIcons.arrow_up_arrow_down,
      title: '列表加载方式',
      current: AppConf().pagination,
      options: const {true: '分页加载', false: '连续滚动'},
      onSelected: (value) => setState(() => AppConf().pagination = value),
    );
  }
}
