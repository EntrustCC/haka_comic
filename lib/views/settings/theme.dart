import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/providers/theme_mode_provider.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/views/settings/theme_icon.dart';
import 'package:haka_comic/views/settings/theme_switch.dart';
import 'package:haka_comic/views/settings/widgets/menu_list_tile.dart';

class Theme extends StatelessWidget {
  const Theme({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.themeModeSelector((p) => p.themeMode);
    return MenuListTile.withAction(
      icon: Icons.contrast_outlined,
      title: '主题模式',
      value: themeMode.title,
      onTap: () {
        showModalBottomSheet(
          context: context,
          backgroundColor: Colors.transparent,
          useSafeArea: true,
          constraints: const BoxConstraints(maxWidth: 400),
          isScrollControlled: true,
          builder: (context) {
            // 注意：本文件定义了 `Theme` 类，会遮蔽 Material 的 `Theme`，
            // 所以这里不能写 `Theme.of(context)`，改用 context 扩展。
            final isDark = context.brightness == Brightness.dark;
            return Container(
              margin: const .only(bottom: 10.0),
              padding: const .symmetric(vertical: 16, horizontal: 20),
              decoration: BoxDecoration(
                color: isDark
                    ? AppTheme.darkCardBackground
                    : AppTheme.cardBackground,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 5,
                    width: 36,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.darkFill
                          : const Color(0xFFC7C7CC),
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const ThemeIcon(),
                  const SizedBox(height: 20),
                  const Text('选择主题模式', style: AppTheme.title),
                  const SizedBox(height: 4),
                  Text(
                    '选择System，亮暗模式会随着系统模式的变化而变化',
                    textAlign: TextAlign.center,
                    style: AppTheme.caption.copyWith(
                      color: isDark
                          ? AppTheme.darkSecondaryLabel
                          : AppTheme.secondaryLabel,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const ThemeSwitch(),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
