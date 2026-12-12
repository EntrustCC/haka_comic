import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/views/settings/widgets/menu_list_tile.dart';

enum ComicBlockMode {
  simple('简洁'),
  detailed('详细');

  final String displayName;

  const ComicBlockMode(this.displayName);

  static ComicBlockMode fromDisplayName(String? displayName) {
    return ComicBlockMode.values.firstWhere(
      (mode) => mode.displayName == displayName,
      orElse: () => detailed,
    );
  }
}

class BrowseMode extends StatelessWidget {
  const BrowseMode({super.key, required this.onChanged});
  final ValueChanged<ComicBlockMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return MenuListTile<ComicBlockMode>.withValue(
      icon: CupertinoIcons.rectangle_grid_1x2,
      title: '列表样式',
      current: AppConf().comicBlockMode,
      options: {
        for (final mode in ComicBlockMode.values) mode: mode.displayName,
      },
      onSelected: onChanged,
    );
  }
}
