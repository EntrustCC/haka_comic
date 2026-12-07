import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/providers/theme_color_provider.dart';
import 'package:haka_comic/views/settings/widgets/menu_list_tile.dart';

class ThemeColor extends StatelessWidget {
  const ThemeColor({super.key});

  static final List<String> _colors = [
    ...ThemeColorOption.values.map((e) => e.title),
  ];

  @override
  Widget build(BuildContext context) {
    final themeColor = context.themeColorSelector((p) => p.themeColor);
    return MenuListTile.withValue(
      title: '主题颜色',
      value: themeColorLabel(themeColor),
      icon: Icons.color_lens_outlined,
      items: _colors.map((String color) {
        return PopupMenuItem(
          value: color,
          child: ListTile(
            title: Text(_colorLabel(color)),
            selected: color == themeColor.title,
          ),
        );
      }).toList(),
      onSelected: (value) => context.themeColorReader.themeColor =
          ThemeColorOption.fromTitle(value),
    );
  }

  String _colorLabel(String storedValue) =>
      themeColorLabel(ThemeColorOption.fromTitle(storedValue));
}

/// 保持原有存储值的兼容入口。
String themeColorLabel(ThemeColorOption color) => switch (color) {
  ThemeColorOption.system => '跟随系统',
  ThemeColorOption.red => '红色',
  ThemeColorOption.pink => '粉色',
  ThemeColorOption.green => '绿色',
  ThemeColorOption.blue => '蓝色',
  ThemeColorOption.yellow => '黄色',
  ThemeColorOption.orange => '橙色',
  ThemeColorOption.purple => '紫色',
};
