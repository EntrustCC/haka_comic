import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/providers/theme_mode_provider.dart';
import 'package:cc_comic/views/settings/widgets/menu_list_tile.dart';

class Theme extends StatelessWidget {
  const Theme({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.themeModeSelector((p) => p.themeMode);
    return MenuListTile<ThemeModeOption>.withValue(
      icon: CupertinoIcons.circle_lefthalf_fill,
      title: '主题模式',
      current: mode,
      options: const {
        ThemeModeOption.system: '跟随系统',
        ThemeModeOption.light: '浅色',
        ThemeModeOption.dark: '深色',
      },
      optionSymbol: (item) => switch (item) {
        ThemeModeOption.system => 'circle.lefthalf.filled',
        ThemeModeOption.light => 'sun.max',
        ThemeModeOption.dark => 'moon',
      },
      optionIcon: (item) => Icon(switch (item) {
        ThemeModeOption.system => CupertinoIcons.circle_lefthalf_fill,
        ThemeModeOption.light => CupertinoIcons.sun_max,
        ThemeModeOption.dark => CupertinoIcons.moon,
      }, size: 21),
      onSelected: (value) => context.themeModeReader.themeMode = value,
    );
  }
}
