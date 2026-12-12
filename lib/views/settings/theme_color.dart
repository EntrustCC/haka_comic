import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/providers/theme_color_provider.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/views/settings/widgets/menu_list_tile.dart';

class ThemeColor extends StatelessWidget {
  const ThemeColor({super.key});

  @override
  Widget build(BuildContext context) {
    final color = context.themeColorSelector((p) => p.themeColor);
    return MenuListTile<ThemeColorOption>.withValue(
      title: '主题颜色',
      icon: CupertinoIcons.paintbrush,
      current: color,
      options: const {
        ThemeColorOption.system: '默认蓝色',
        ThemeColorOption.red: '红色',
        ThemeColorOption.pink: '粉色',
        ThemeColorOption.green: '绿色',
        ThemeColorOption.blue: '蓝色',
        ThemeColorOption.yellow: '黄色',
        ThemeColorOption.orange: '橙色',
        ThemeColorOption.purple: '紫色',
      },
      optionIcon: (option) => Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: option == ThemeColorOption.system
              ? AppTheme.tint
              : option.color,
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
            width: AppTheme.hairline,
          ),
          shape: BoxShape.circle,
        ),
      ),
      onSelected: (value) => context.themeColorReader.themeColor = value,
    );
  }
}
