import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' show Icons;
import 'package:haka_comic/providers/theme_mode_provider.dart';
import 'package:haka_comic/views/settings/widgets/menu_list_tile.dart';

class Theme extends StatelessWidget {
  const Theme({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.themeModeSelector((p) => p.themeMode);
    return MenuListTile.withAction(
      icon: Icons.contrast_outlined,
      title: '主题模式',
      value: themeModeModeLabel(themeMode),
      onTap: () {
        showCupertinoModalPopup<void>(
          context: context,
          builder: (context) {
            return SafeArea(
              top: false,
              child: CupertinoActionSheet(
                title: const Text('主题模式'),
                message: const Text('“跟随系统”会随设备的亮暗模式自动变化'),
                actions: [
                  for (final mode in ThemeModeOption.values)
                    CupertinoActionSheetAction(
                      isDefaultAction: mode == themeMode,
                      onPressed: () {
                        context.themeModeReader.themeMode = mode;
                        Navigator.of(context).pop();
                      },
                      child: Text(themeModeModeLabel(mode)),
                    ),
                ],
                cancelButton: CupertinoActionSheetAction(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('取消'),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// 设置仍保存原有英文枚举名，仅界面展示中文。
String themeModeModeLabel(ThemeModeOption mode) => switch (mode) {
  ThemeModeOption.system => '跟随系统',
  ThemeModeOption.light => '浅色',
  ThemeModeOption.dark => '深色',
};
